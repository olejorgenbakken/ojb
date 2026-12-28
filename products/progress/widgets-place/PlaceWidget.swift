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
}

private struct ContextProvider: TimelineProvider {
  private let logger = Logger(subsystem: "party.lmfaole.progress.widgets.place", category: "location")

  func placeholder(in context: Context) -> ContextEntry {
    ContextEntry(date: .now, data: .example, nearAt: nil, locationUnavailable: false)
  }

  func getSnapshot(in context: Context, completion: @escaping (ContextEntry) -> Void) {
    if context.isPreview {
      completion(ContextEntry(date: .now, data: .example, nearAt: nil, locationUnavailable: false))
    } else {
      Task { completion(await entry()) }
    }
  }

  func getTimeline(in context: Context, completion: @escaping (Timeline<ContextEntry>) -> Void) {
    Task {
      let first = await entry()
      let calendar = Calendar.current
      guard let tomorrow = calendar.date(
        byAdding: .day, value: 1, to: calendar.startOfDay(for: first.date))
      else {
        logger.error("Could not calculate the next day for the widget timeline.")
        completion(Timeline(entries: [first], policy: .after(first.date.addingTimeInterval(3600))))
        return
      }
      let expiry = first.nearAt?.addingTimeInterval(60)
      let dates = first.data?.changes(
        after: first.date, before: tomorrow, including: [expiry].compactMap { $0 }) ?? []
      var entries = [first] + dates.map { date in
        let locationExpired = expiry.map { $0 <= date } ?? false
        return ContextEntry(
          date: date, data: first.data, nearAt: locationExpired ? nil : first.nearAt,
          locationUnavailable: first.locationUnavailable || locationExpired)
      }
      entries.append(ContextEntry(date: tomorrow, data: nil, nearAt: nil, locationUnavailable: false))
      completion(Timeline(
        entries: entries, policy: .after(min(tomorrow, first.date.addingTimeInterval(3600)))))
    }
  }

  private func entry() async -> ContextEntry {
    let data: WidgetData
    do {
      data = try WidgetData.read()
    } catch {
      logger.error("Could not read the widget snapshot: \(error.localizedDescription)")
      return ContextEntry(date: .now, data: nil, nearAt: nil, locationUnavailable: false)
    }
    let now = Date.now
    guard data.isCurrent(at: now) else {
      return ContextEntry(date: now, data: nil, nearAt: nil, locationUnavailable: false)
    }
    guard !data.active, data.training != nil, !data.places.isEmpty,
      CLLocationManager().isAuthorizedForWidgetUpdates
    else { return ContextEntry(date: now, data: data, nearAt: nil, locationUnavailable: false) }
    let location = await currentLocation()
    let updated = Date.now
    guard data.isCurrent(at: updated) else {
      return ContextEntry(date: updated, data: nil, nearAt: nil, locationUnavailable: false)
    }
    let near = location.flatMap { sample in
      data.places.contains {
        CLLocation(latitude: $0.latitude, longitude: $0.longitude)
          .distance(from: CLLocation(latitude: sample.latitude, longitude: sample.longitude)) < 200
      } ? sample.date : nil
    }
    return ContextEntry(date: updated, data: data, nearAt: near, locationUnavailable: location == nil)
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
          Logger(subsystem: "party.lmfaole.progress.widgets.place", category: "location")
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
          Logger(subsystem: "party.lmfaole.progress.widgets.place", category: "location")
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
              Label("Eat next", systemImage: "fork.knife").font(.headline)
              Text(suggestion)
              Text("Logged on this iPhone").font(.caption).foregroundStyle(.secondary)
            }
            .privacySensitive()
          case .recovery(let recovering):
            Label("Recovery", systemImage: "figure").font(.headline)
            Text(
              recovering == 0 ? "All muscles rested" :
                "\(recovering) \(recovering == 1 ? "muscle" : "muscles") recovering"
            )
          case .next(let training):
            trainingView(training, title: "Next session")
          case .empty:
            Text("Open Stabel to set up a session.")
          }
        } else {
          Text("Stabel is unavailable. Open the app to update.")
        }
        if entry.locationUnavailable {
          Text("Location unavailable").font(.caption).foregroundStyle(.secondary)
        }
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
      .containerBackground(.background, for: .widget)
    }
    .configurationDisplayName("Stabel")
    .description("Training, food or recovery for the moment.")
    .supportedFamilies([.systemSmall, .systemMedium])
  }

  private func trainingView(_ training: WidgetData.Training, title: String) -> some View {
    VStack(alignment: .leading) {
      Label(title, systemImage: "dumbbell").font(.headline)
      Text(training.name)
      if let exercise = training.exercise { Text(exercise) }
      if let set = training.set { Text(set).privacySensitive() }
    }
  }
}
