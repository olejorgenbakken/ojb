import CoreLocation
import SwiftUI
import WeatherKit

/// The weather where the phone is. It is only asked for when the body dresses for it.
@MainActor @Observable final class Outside {
  static let shared = Outside()
  private(set) var climate: Climate?
  private(set) var source: WeatherAttribution?
  /// The weather was asked for and did not come.
  private(set) var isMissing = false
  @ObservationIgnored private var asked: (at: Date, point: Spot.Point)?

  /// Apple gets the point to one decimal, which is about ten kilometres. An answer lasts an hour.
  func look(at point: Spot.Point?) async {
    guard let point else {
      forget()
      isMissing = true
      return
    }
    let near = Spot.Point(
      latitude: (point.latitude * 10).rounded() / 10,
      longitude: (point.longitude * 10).rounded() / 10)
    if let asked, asked.point == near, asked.at.timeIntervalSinceNow > -3600 { return }
    do {
      let service = WeatherService.shared
      let now = try await service.weather(
        for: CLLocation(latitude: near.latitude, longitude: near.longitude), including: .current)
      let source = try await service.attribution
      let felt = now.apparentTemperature.converted(to: .celsius).value
      // Snow is dressed for as cold, not as rain.
      climate = Climate(felt: felt, rains: now.precipitationIntensity.value > 0 && felt > 2)
      (self.source, asked, isMissing) = (source, (.now, near), false)
    } catch is CancellationError {
    } catch {
      forget()
      isMissing = true
    }
  }
  func forget() { (climate, source, asked, isMissing) = (nil, nil, nil, false) }

  /// Apple asks for its mark and a link to its sources wherever its weather is used.
  struct Source: View {
    var of: WeatherAttribution
    @Environment(\.colorScheme) private var scheme
    var body: some View {
      Link(destination: of.legalPageURL) {
        HStack {
          AsyncImage(url: scheme == .dark ? of.combinedMarkDarkURL : of.combinedMarkLightURL) {
            $0.resizable().scaledToFit()
          } placeholder: {
            Text(of.serviceName)
          }.frame(height: 16)
          Spacer()
          Text("Data sources").foregroundStyle(.secondary)
        }
      }
      .accessibilityElement(children: .ignore)
      .accessibilityLabel("\(of.serviceName), data sources").accessibilityAddTraits(.isLink)
    }
  }
}
