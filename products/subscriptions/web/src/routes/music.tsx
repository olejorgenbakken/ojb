import { createSignal, For, Show } from "solid-js";

import { createLive, failed, Fetched } from "../live";
import { supabase } from "../supabase";
import { Title } from "../title";

const count = new Intl.NumberFormat("nb-NO");

async function fetchMusic(period: string) {
  const [periods, artists, tracks] = await Promise.all([
    supabase
      .from("listening_periods")
      .select()
      .order("period", { ascending: false }),
    supabase
      .from("top_artists_by_period")
      .select("artist, play_count")
      .eq("period", period)
      .order("position"),
    supabase
      .from("top_tracks_by_period")
      .select("title, artist, play_count")
      .eq("period", period)
      .order("position"),
  ]);
  if (periods.error) {
    return failed("Read listening_periods", periods.error);
  }
  if (artists.error) {
    return failed("Read top_artists_by_period", artists.error);
  }
  if (tracks.error) {
    return failed("Read top_tracks_by_period", tracks.error);
  }
  return {
    period,
    periods: periods.data.flatMap((row) => row.period ?? []),
    artists: artists.data,
    tracks: tracks.data,
  };
}

function formatPeriod(period: string) {
  switch (period) {
    case "last_30_days":
      return "Last 30 days";
    case "all_time":
      return "All time";
    default:
      return period;
  }
}

export default function Music() {
  const [period, setPeriod] = createSignal("last_30_days");
  const live = createLive(["listening_history"], fetchMusic, period);

  return (
    <>
      <Title>Music</Title>
      <Fetched live={live} noun="plays">
        {(value) => (
          <>
            <p>
              <label>
                Period{" "}
                <select
                  onChange={(event) => {
                    setPeriod(event.target.value);
                  }}
                >
                  <For each={value().periods}>
                    {(option) => (
                      <option value={option} selected={option === period()}>
                        {formatPeriod(option)}
                      </option>
                    )}
                  </For>
                </select>
              </label>
            </p>
            <Show
              when={value().period === period()}
              fallback={
                <Show when={live.result.loading}>
                  <p>Fetched 0 plays</p>
                </Show>
              }
            >
              <Show when={value().artists.length} fallback={<p>No plays</p>}>
                <h2>Artists</h2>
                <table>
                  <thead>
                    <tr>
                      <th scope="col">Artist</th>
                      <th scope="col">Plays</th>
                    </tr>
                  </thead>
                  <tbody>
                    <For each={value().artists}>
                      {(row) => (
                        <tr>
                          <th scope="row">{row.artist}</th>
                          <td>{count.format(row.play_count ?? 0)}</td>
                        </tr>
                      )}
                    </For>
                  </tbody>
                </table>
                <h2>Tracks</h2>
                <table>
                  <thead>
                    <tr>
                      <th scope="col">Track</th>
                      <th scope="col">Artist</th>
                      <th scope="col">Plays</th>
                    </tr>
                  </thead>
                  <tbody>
                    <For each={value().tracks}>
                      {(row) => (
                        <tr>
                          <th scope="row">{row.title}</th>
                          <td>{row.artist}</td>
                          <td>{count.format(row.play_count ?? 0)}</td>
                        </tr>
                      )}
                    </For>
                  </tbody>
                </table>
              </Show>
            </Show>
          </>
        )}
      </Fetched>
    </>
  );
}
