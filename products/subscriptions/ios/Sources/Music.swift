import OJBTokens
@_spi(Experimental) import Supabase
import SwiftUI

private struct Ranking {
  let period: String
  let periods: [String]
  let artists: [TopArtistsByPeriod]
  let tracks: [TopTracksByPeriod]
}

struct MusicPage: View {
  @State private var live = Live<Ranking>()
  @State private var period = "last_30_days"

  var body: some View {
    Page("Music") {
      Fetched(live, "plays") { ranking in
        Section {
          Picker("Period", selection: $period) {
            ForEach(ranking.periods, id: \.self) { Text(name(of: $0)) }
          }
        }
        if ranking.period == period {
          RankingList(ranking: ranking)
        } else if live.error == nil {
          Text("Fetched 0 plays")
        }
      }
    }
    .task(id: period) {
      await live.follow(["listening_history"]) { [period] in try await fetch(period) }
    }
  }

  private func fetch(_ period: String) async throws -> Ranking {
    async let periods = read("listening_periods") {
      try await supabase.from(ListeningPeriods.self).select()
        .order { $0.period.desc() }
        .execute().value
    }
    async let artists = read("top_artists_by_period") {
      try await supabase.from(TopArtistsByPeriod.self).select()
        .where { $0.period.eq(period) }
        .order { $0.position.asc() }
        .execute().value
    }
    async let tracks = read("top_tracks_by_period") {
      try await supabase.from(TopTracksByPeriod.self).select()
        .where { $0.period.eq(period) }
        .order { $0.position.asc() }
        .execute().value
    }
    return Ranking(
      period: period, periods: try await periods.compactMap(\.period),
      artists: try await artists, tracks: try await tracks)
  }

  private func name(of period: String) -> String {
    switch period {
    case "last_30_days": "Last 30 days"
    case "all_time": "All time"
    default: period
    }
  }
}

private struct RankingList: View {
  let ranking: Ranking

  var body: some View {
    if ranking.artists.isEmpty {
      Text("No plays")
    } else {
      Section("Artists") {
        ForEach(ranking.artists, id: \.position) {
          Row(title: $0.artist, amount: count($0.playCount))
        }
      }
      Section("Tracks") {
        ForEach(ranking.tracks, id: \.position) {
          Row(title: $0.title ?? "Unknown", details: $0.artist, amount: count($0.playCount))
        }
      }
    }
  }

  private func count(_ plays: Int) -> String {
    plays.formatted(.number.locale(Locale(identifier: "nb_NO")))
  }
}
