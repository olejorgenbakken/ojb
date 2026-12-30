import CoreLocation
import os
import SwiftUI
import WidgetKit

@main struct PlaceWidgets: WidgetBundle {
  var body: some Widget { ContextWidget() }
}

private struct ContextEntry: TimelineEntry {
  var date: Date
  var data: WidgetData?
  var nearAt: Date?
  var locationUnavailable: Bool
  var isLocked = false

  /// What it shows.
  var link: WidgetLink {
    switch data?.relevance(at: date, nearby: nearAt != nil) {
    case .food: .food
    case .recovery: .recovery
    default: .session
    }
  }
}

private struct ContextProvider: TimelineProvider {
  private let logger = Logger(subsystem: "ojb.stabel.place", category: "location")

  func placeholder(in context: Context) -> ContextEntry {
    ContextEntry(date: .now, data: .example, nearAt: nil, locationUnavailable: false)
  }

  func getSnapshot(in context: Context, completion: @escaping (ContextEntry) -> Void) {
    if context.isPreview {
      completion(ContextEntry(date: .now, data: .example, nearAt: nil, locationUnavailable: false))
    } else {
      Task { completion(await entry(read())) }
    }
  }

  func getTimeline(in context: Context, completion: @escaping (Timeline<ContextEntry>) -> Void) {
    Task {
      let copy = read()
      let first = await entry(copy)
      let end = WidgetData.timeline(from: first.date)
      let expiry = first.nearAt?.addingTimeInterval(60)
      let other = WidgetData.nights(after: first.date, before: end) + [expiry].compactMap { $0 }
      let dates = copy.data?.changes(after: first.date, before: end, including: other) ?? other
      let entries = [first] + dates.map { date in
        let locationExpired = expiry.map { $0 <= date } ?? false
        return ContextEntry(
          date: date, data: copy.data?.carried(to: date),
          nearAt: locationExpired ? nil : first.nearAt,
          locationUnavailable: !WidgetData.isNight(at: date)
            && (first.locationUnavailable || locationExpired),
          isLocked: copy.isLocked)
      }
      var next = copy.nextRead(after: first.date)
      if let data = copy.data, usesLocation(data) {
        next = first.date.addingTimeInterval(3600)
        if WidgetData.isNight(at: next) { next = WidgetData.morning(after: next) ?? next }
      }
      completion(Timeline(entries: entries, policy: .after(next)))
    }
  }

  private func read() -> WidgetCopy {
    do {
      return try .read()
    } catch {
      logger.error("Could not read the widget snapshot: \(error.localizedDescription)")
      return WidgetCopy()
    }
  }

  private func usesLocation(_ data: WidgetData) -> Bool {
    data.training != nil && !data.places.isEmpty
      && CLLocationManager().isAuthorizedForWidgetUpdates
  }

  private func entry(_ copy: WidgetCopy) async -> ContextEntry {
    let now = Date.now
    let current = copy.data?.carried(to: now)
    guard let current, !current.active, !WidgetData.isNight(at: now), usesLocation(current) else {
      return ContextEntry(
        date: now, data: current, nearAt: nil, locationUnavailable: false, isLocked: copy.isLocked)
    }
    let location = await currentLocation()
    let near = location.flatMap { sample in
      current.places.contains {
        CLLocation(latitude: $0.latitude, longitude: $0.longitude)
          .distance(from: CLLocation(latitude: sample.latitude, longitude: sample.longitude)) < 200
      } ? sample.date : nil
    }
    let updated = Date.now
    return ContextEntry(
      date: updated, data: copy.data?.carried(to: updated), nearAt: near,
      locationUnavailable: location == nil)
  }

  private struct Sample: Sendable {
    var latitude: Double, longitude: Double
    var date: Date
  }

  private func currentLocation() async -> Sample? {
    let session = CLServiceSession(authorization: .whenInUse)
    defer { session.invalidate() }
    return await withTaskGroup(of: Sample?.self) { group in
      group.addTask {
        do {
          for try await update in CLLocationUpdate.liveUpdates() {
            if update.authorizationDenied || update.authorizationDeniedGlobally { return nil }
            guard let location = update.location, location.horizontalAccuracy >= 0,
              location.horizontalAccuracy < 150,
              (0...15).contains(Date.now.timeIntervalSince(location.timestamp))
            else { continue }
            return Sample(
              latitude: location.coordinate.latitude, longitude: location.coordinate.longitude,
              date: location.timestamp)
          }
        } catch {
          Logger(subsystem: "ojb.stabel.place", category: "location")
            .error("Could not read the widget location: \(error.localizedDescription)")
        }
        return nil
      }
      group.addTask {
        do {
          try await Task.sleep(for: .seconds(8))
        } catch is CancellationError {
          return nil
        } catch {
          Logger(subsystem: "ojb.stabel.place", category: "location")
            .error("Could not wait for the widget location: \(error.localizedDescription)")
        }
        return nil
      }
      let sample = await group.next() ?? nil
      group.cancelAll()
      return sample
    }
  }
}

private struct ContextWidget: Widget {
  var body: some WidgetConfiguration {
    StaticConfiguration(kind: "context", provider: ContextProvider()) { entry in
      VStack(alignment: .leading) {
        if let data = entry.data {
          switch data.relevance(at: entry.date, nearby: entry.nearAt != nil) {
          case .active(let training):
            trainingView(training, title: "Training")
          case .nearby(let training):
            trainingView(training, title: "Next session")
            if let nearAt = entry.nearAt {
              Text("Near a saved place at \(nearAt, style: .time)")
                .font(.caption).foregroundStyle(.secondary).privacySensitive()
            }
          case .food(let suggestion):
            VStack(alignment: .leading) {
              AreaLabel("Eat next", "fork.knife", .food)
              Text(suggestion)
              Text("Logged on this iPhone").font(.caption).foregroundStyle(.secondary)
            }
            .privacySensitive()
          case .night:
            NightView(
              line: data.recoveryTonight(at: entry.date) ?? "The weights are resting too.",
              detail: data.training.map { "Next session: \($0.name)" })
          case .recovery(let recovering):
            AreaLabel("Recovery", "bed.double", .recovery)
            Text(
              recovering == 0 ? "All muscles rested" :
                "\(recovering) \(recovering == 1 ? "muscle" : "muscles") recovering"
            )
          case .next(let training):
            trainingView(training, title: "Next session")
          case .empty:
            Text("Open Stabel to set up a session.")
          }
        } else if WidgetData.isNight(at: entry.date) {
          NightView(line: "The weights are resting too.")
        } else {
          Text(
            entry.isLocked
              ? "Unlock iPhone to update." : "Stabel is unavailable. Open the app to update.")
        }
        if entry.locationUnavailable {
          Text("Location unavailable").font(.caption).foregroundStyle(.secondary)
        }
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
      .containerBackground(.background, for: .widget)
      .widgetURL(entry.link.url)
    }
    .configurationDisplayName("Stabel")
    .description("Training, food or recovery for the moment.")
    .supportedFamilies([.systemSmall, .systemMedium])
  }

  private func trainingView(_ training: WidgetData.Training, title: String) -> some View {
    VStack(alignment: .leading) {
      AreaLabel(title, "dumbbell", .brandText)
      Text(training.name)
      if let exercise = training.exercise { Text(exercise) }
      if let set = training.set { Text(set).privacySensitive() }
    }
  }
}
