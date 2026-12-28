import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2.49.1";

const url = Deno.env.get("SUPABASE_URL")!;
const secretMap = JSON.parse(Deno.env.get("SUPABASE_SECRET_KEYS") ?? "{}");
const serviceKey =
  secretMap.default ?? Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";
if (!serviceKey)
  throw new Error("No Supabase service/secret key is configured");
const supabase = createClient(url, serviceKey, {
  auth: { persistSession: false },
});

// Only the worker may call it. It has the service key, and sends it.
function authorized(req: Request): boolean {
  const key = req.headers.get("apikey") ?? "";
  if (!key || key.length !== serviceKey.length) return false;
  let diff = 0;
  for (let i = 0; i < key.length; i++)
    diff |= key.charCodeAt(i) ^ serviceKey.charCodeAt(i);
  return diff === 0;
}

const DEFAULT_FEED = "https://letterboxd.com/olejorgenbakken/rss/";

function decodeEntities(s: string): string {
  return s
    .replace(/<!\[CDATA\[([\s\S]*?)\]\]>/g, "$1")
    .replace(/&#x([0-9a-f]+);/gi, (_, hex) =>
      String.fromCodePoint(parseInt(hex, 16)),
    )
    .replace(/&#(\d+);/g, (_, dec) => String.fromCodePoint(parseInt(dec, 10)))
    .replace(/&amp;/g, "&")
    .replace(/&lt;/g, "<")
    .replace(/&gt;/g, ">")
    .replace(/&quot;/g, '"')
    .replace(/&apos;/g, "'")
    .replace(/&nbsp;/g, " ")
    .trim();
}

function readTag(xml: string, name: string): string {
  const escaped = name.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
  const m = xml.match(
    new RegExp(
      "<" + escaped + "(?:\\s[^>]*)?>([\\s\\S]*?)</" + escaped + ">",
      "i",
    ),
  );
  return m ? decodeEntities(m[1]) : "";
}

function normalizeFilmUrl(link: string): string | null {
  if (!link) return null;
  const m = link.match(/letterboxd\.com\/(?:[^/]+\/)?film\/([^/?#]+)/i);
  return m ? `https://letterboxd.com/film/${m[1]}/` : null;
}

function extractReview(descHtml: string): string | null {
  if (!descHtml) return null;
  let cleaned = descHtml
    // Remove poster image paragraph(s) and standalone images
    .replace(/<p[^>]*>\s*<img[^>]*>\s*<\/p>/gi, "")
    .replace(/<img[^>]*>/gi, "")
    // Remove Letterboxd's auto-generated "Watched on ..." boilerplate
    .replace(
      /<p[^>]*>\s*Watched on [A-Za-z]+,?\s+[A-Za-z]+\s+\d{1,2},\s+\d{4}\.?\s*<\/p>/gi,
      "",
    )
    // Convert paragraph / line breaks to newlines
    .replace(/<\/p>\s*<p[^>]*>/gi, "\n\n")
    .replace(/<br\s*\/?>/gi, "\n")
    // Strip remaining HTML tags
    .replace(/<[^>]+>/g, "");
  cleaned = decodeEntities(cleaned)
    .replace(/[ \t]+\n/g, "\n")
    .replace(/\n{3,}/g, "\n\n")
    .trim();
  if (
    !cleaned ||
    /^Watched on [A-Za-z]+,?\s+[A-Za-z]+\s+\d{1,2},\s+\d{4}\.?$/i.test(cleaned)
  ) {
    return null;
  }
  return cleaned;
}

function escapeIlike(s: string): string {
  return s.replace(/\\/g, "\\\\").replace(/%/g, "\\%").replace(/_/g, "\\_");
}

function parsePositiveInt(s: string): number | null {
  if (!s || !/^\d+$/.test(s.trim())) return null;
  const n = Number(s.trim());
  return Number.isSafeInteger(n) && n > 0 ? n : null;
}

function parseRating(s: string): number | null {
  if (!s) return null;
  const n = Number(s.trim());
  if (!Number.isFinite(n) || n < 0.5 || n > 5.0) return null;
  return Math.round(n * 10) / 10;
}

async function findOrCreateMovie(params: {
  title: string;
  year: number | null;
  tmdbId: number | null;
  letterboxdUrl: string | null;
}): Promise<{ id: string; created: boolean }> {
  const { title, year, tmdbId, letterboxdUrl } = params;

  // 1. Match by tmdb_id first when available
  if (tmdbId !== null) {
    const { data: byTmdb, error } = await supabase
      .from("movies")
      .select("id")
      .eq("tmdb_id", tmdbId)
      .maybeSingle();
    if (error) throw error;
    if (byTmdb) return { id: byTmdb.id, created: false };
  }

  // 2. Exact title + release_year
  if (year !== null) {
    const { data: exact, error } = await supabase
      .from("movies")
      .select("id")
      .eq("title", title)
      .eq("release_year", year)
      .maybeSingle();
    if (error) throw error;
    if (exact) return { id: exact.id, created: false };
  }

  // 3. Case-insensitive title + release_year
  const { data: ilikeRows, error: ilikeErr } = await supabase
    .from("movies")
    .select("id,title,release_year")
    .ilike("title", escapeIlike(title))
    .limit(10);
  if (ilikeErr) throw ilikeErr;

  const lowerTitle = title.toLowerCase();
  const ciExact = (ilikeRows ?? []).filter(
    (m) => m.title.toLowerCase() === lowerTitle,
  );
  const yearMatches =
    year !== null ? ciExact.filter((m) => m.release_year === year) : ciExact;
  if (yearMatches.length === 1) {
    return { id: yearMatches[0].id, created: false };
  }
  if (
    year !== null &&
    yearMatches.length === 0 &&
    ciExact.length === 1 &&
    ciExact[0].release_year === null
  ) {
    return { id: ciExact[0].id, created: false };
  }

  // 4. Auto-insert new movie matching existing table conventions
  const insertRow = {
    title,
    release_year: year,
    tmdb_id: tmdbId,
    letterboxd_url: letterboxdUrl,
    confidence: tmdbId !== null ? "high" : "medium",
    match_method:
      tmdbId !== null ? "letterboxd_rss_tmdb_id" : "letterboxd_rss_title_year",
  };

  const { data: inserted, error: insErr } = await supabase
    .from("movies")
    .insert(insertRow)
    .select("id")
    .single();

  if (!insErr && inserted) {
    return { id: inserted.id, created: true };
  }

  // Handle unique constraint race (23505) by re-querying
  if (insErr?.code === "23505") {
    if (tmdbId !== null) {
      const { data: retryTmdb } = await supabase
        .from("movies")
        .select("id")
        .eq("tmdb_id", tmdbId)
        .maybeSingle();
      if (retryTmdb) return { id: retryTmdb.id, created: false };
    }
    if (year !== null) {
      const { data: retryTitle } = await supabase
        .from("movies")
        .select("id")
        .eq("title", title)
        .eq("release_year", year)
        .maybeSingle();
      if (retryTitle) return { id: retryTitle.id, created: false };
    }
  }

  throw insErr ?? new Error("Failed to insert movie");
}

async function handleDiary(req: Request): Promise<Response> {
  if (req.method !== "POST") return new Response("POST only", { status: 405 });
  try {
    let feedUrl = DEFAULT_FEED;
    try {
      const body = await req.json().catch(() => ({}));
      if (
        typeof body?.feed_url === "string" &&
        body.feed_url.startsWith("https://letterboxd.com/")
      ) {
        feedUrl = body.feed_url;
      }
    } catch {
      /* default feed */
    }

    const res = await fetch(feedUrl, {
      headers: { "User-Agent": "PersonalMediaSync/1.0" },
    });
    if (!res.ok) throw new Error("RSS HTTP " + res.status);
    const body = await res.text();
    const entries = [...body.matchAll(/<item[^>]*>([\s\S]*?)<\/item>/gi)];
    if (!entries.length) throw new Error("No RSS items parsed");

    let inserted = 0;
    let updated = 0;
    let skipped = 0;
    let nonWatchItems = 0;
    let moviesCreated = 0;

    for (const [, item] of entries) {
      const watchedDate =
        readTag(item, "letterboxd:watchedDate") || readTag(item, "watchedDate");
      let filmTitle = readTag(item, "letterboxd:filmTitle");
      let filmYear = parsePositiveInt(readTag(item, "letterboxd:filmYear"));

      // Fallback to <title> parsing only if structured <letterboxd:filmTitle> is missing
      if (!filmTitle) {
        const rawTitle = readTag(item, "title");
        const withoutRating = rawTitle.replace(/\s+-\s+★.*$/, "").trim();
        if (!filmYear) {
          filmYear = parsePositiveInt(
            withoutRating.match(/,\s*(\d{4})$/)?.[1] ??
              withoutRating.match(/\((\d{4})\)$/)?.[1] ??
              "",
          );
        }
        filmTitle = withoutRating
          .replace(/,\s*\d{4}$/, "")
          .replace(/\s+\(\d{4}\)$/, "")
          .trim();
      }

      // Skip non-watch RSS entries (e.g. lists)
      if (!filmTitle || !watchedDate) {
        nonWatchItems++;
        continue;
      }

      const d = new Date(watchedDate);
      if (Number.isNaN(d.getTime())) {
        skipped++;
        continue;
      }

      const tmdbId = parsePositiveInt(readTag(item, "tmdb:movieId"));
      const rating = parseRating(readTag(item, "letterboxd:memberRating"));
      const link = readTag(item, "link");
      const letterboxdUrl = normalizeFilmUrl(link);
      const review = extractReview(readTag(item, "description"));

      const movie = await findOrCreateMovie({
        title: filmTitle,
        year: filmYear,
        tmdbId,
        letterboxdUrl,
      });
      if (movie.created) moviesCreated++;

      const iso = d.toISOString();
      const { data: existingRows, error: existErr } = await supabase
        .from("watch_history")
        .select("id,rating,review")
        .eq("source", "letterboxd")
        .eq("movie_id", movie.id)
        .eq("watched_at", iso)
        .limit(1);
      if (existErr) throw existErr;

      if (existingRows && existingRows.length > 0) {
        const existing = existingRows[0];
        const patch: Record<string, unknown> = {};
        if (existing.rating === null && rating !== null) patch.rating = rating;
        if (existing.review === null && review !== null) patch.review = review;

        if (Object.keys(patch).length > 0) {
          const { error: updErr } = await supabase
            .from("watch_history")
            .update(patch)
            .eq("id", existing.id);
          if (updErr) throw updErr;
          updated++;
        } else {
          skipped++;
        }
        continue;
      }

      const { error: insErr } = await supabase.from("watch_history").insert({
        movie_id: movie.id,
        watched_at: iso,
        source: "letterboxd",
        rating,
        review,
      });
      if (insErr) throw insErr;
      inserted++;
    }

    return Response.json({
      ok: true,
      feed_items: entries.length,
      inserted,
      updated,
      skipped,
      non_watch_items: nonWatchItems,
      movies_created: moviesCreated,
    });
  } catch (e) {
    const msg =
      e instanceof Error
        ? e.message
        : typeof e === "object" && e !== null
          ? JSON.stringify(e)
          : String(e);
    return Response.json({ ok: false, error: msg }, { status: 500 });
  }
}

// ---------------------------------------------------------------------------
// Letterboxd watchlist sync (mode: "watchlist")
// ---------------------------------------------------------------------------

const LB_PROFILE = "olejorgenbakken";
const LB_ACCOUNT_ID = "9d45aded-28c0-45a0-b58e-e5e3511a4aac";
const LB_UA = "PersonalMediaSync/1.0";
const WATCHLIST_BASE = `https://letterboxd.com/${LB_PROFILE}/watchlist/`;
const TIME_BUDGET_MS = 100_000;
const PAGE_CONCURRENCY = 3;
const FILM_CONCURRENCY = 4;
const MAX_PAGES = 40;

type WatchlistItem = {
  position: number;
  slug: string;
  title: string;
  year: number | null;
  film_id: number;
};

type FilmMeta = {
  slug: string;
  url: string;
  title: string | null;
  tmdb_id: number | null;
  imdb_id: string | null;
  director: string | null;
  genres: string[];
  runtime_min: number | null;
  image_url: string | null;
  overview: string | null;
  country: string | null;
  language: string | null;
};

type MovieRow = {
  id: string;
  title: string;
  release_year: number | null;
  tmdb_id: number | null;
  imdb_id: string | null;
  letterboxd_url: string | null;
  director: string | null;
  genres: string[] | null;
  runtime_min: number | null;
  image_url: string | null;
  overview: string | null;
  country: string | null;
  language: string | null;
};

const MOVIE_COLS =
  "id,title,release_year,tmdb_id,imdb_id,letterboxd_url,director,genres,runtime_min,image_url,overview,country,language";

const sleep = (ms: number) => new Promise((r) => setTimeout(r, ms));

async function fetchHtml(u: string): Promise<string> {
  let lastErr = "";
  for (let attempt = 0; attempt < 3; attempt++) {
    try {
      const res = await fetch(u, {
        headers: {
          "User-Agent": LB_UA,
          Accept: "text/html,application/xhtml+xml",
          "Accept-Language": "en",
        },
        signal: AbortSignal.timeout(20_000),
        redirect: "follow",
      });
      if (res.ok) return await res.text();
      lastErr =
        "HTTP " +
        res.status +
        (res.headers.get("cf-mitigated")
          ? " (Cloudflare " + res.headers.get("cf-mitigated") + ")"
          : "");
      if (res.status === 404) break;
    } catch (e) {
      lastErr = e instanceof Error ? e.message : String(e);
    }
    await sleep(800 * (attempt + 1));
  }
  throw new Error("Fetch failed for " + u + ": " + lastErr);
}

async function mapLimit<T, R>(
  items: T[],
  limit: number,
  fn: (item: T, i: number) => Promise<R>,
): Promise<R[]> {
  const out: R[] = new Array(items.length);
  let next = 0;
  async function worker() {
    while (next < items.length) {
      const i = next++;
      out[i] = await fn(items[i], i);
    }
  }
  await Promise.all(
    Array.from({ length: Math.max(1, Math.min(limit, items.length)) }, worker),
  );
  return out;
}

function attr(tag: string, name: string): string | null {
  const m = tag.match(new RegExp("\\s" + name + "=(?:\"([^\"]*)\"|'([^']*)')"));
  if (!m) return null;
  return decodeEntities(m[1] ?? m[2] ?? "");
}

function splitNameYear(name: string): { title: string; year: number | null } {
  const m = name.match(/^(.*\S)\s+\((\d{4})\)$/);
  if (!m) return { title: name.trim(), year: null };
  return { title: m[1].trim(), year: parsePositiveInt(m[2]) };
}

function parseWatchlistPage(html: string): {
  items: Omit<WatchlistItem, "position">[];
  total: number | null;
  skippedNonFilm: number;
} {
  const items: Omit<WatchlistItem, "position">[] = [];
  let skippedNonFilm = 0;
  for (const m of html.matchAll(
    /<div class="react-component" data-component-class="LazyPoster"[^>]*>/g,
  )) {
    const tag = m[0];
    const slug = attr(tag, "data-item-slug");
    const link = attr(tag, "data-item-link");
    const name = attr(tag, "data-item-name");
    const ident = attr(tag, "data-postered-identifier");
    if (!slug || !link || !name)
      throw new Error("Watchlist poster missing slug/link/name");
    if (!/^\/film\/[a-z0-9-]+\/$/.test(link) || link !== `/film/${slug}/`) {
      skippedNonFilm++;
      continue;
    }
    const uid = ident?.match(/"uid":"film:(\d+)"/)?.[1];
    const filmId = uid ? parsePositiveInt(uid) : null;
    if (!filmId)
      throw new Error(
        "Watchlist poster missing Letterboxd film id for " + slug,
      );
    const { title, year } = splitNameYear(name);
    items.push({ slug, title, year, film_id: filmId });
  }
  const totalRaw = html.match(/js-watchlist-count">\s*([\d,]+)/)?.[1];
  const total = totalRaw ? Number(totalRaw.replace(/,/g, "")) : null;
  return {
    items,
    total: Number.isFinite(total as number) ? total : null,
    skippedNonFilm,
  };
}

async function scrapeWatchlist(): Promise<{
  items: WatchlistItem[];
  total: number;
  pages: number;
}> {
  const first = parseWatchlistPage(await fetchHtml(WATCHLIST_BASE));
  if (first.total === null)
    throw new Error("Could not read watchlist title count");
  if (first.skippedNonFilm)
    throw new Error(
      "Watchlist contains " + first.skippedNonFilm + " non-film entries",
    );
  const all = [...first.items];
  let pages = 1;
  const perPage = first.items.length;
  if (perPage === 0) throw new Error("Watchlist page 1 contained no films");
  // Fetch remaining pages until the reported total is reached
  while (all.length < first.total) {
    if (pages >= MAX_PAGES) throw new Error("Too many watchlist pages");
    const batch: number[] = [];
    while (
      all.length + batch.length * perPage < first.total &&
      batch.length < PAGE_CONCURRENCY &&
      pages + batch.length < MAX_PAGES
    ) {
      batch.push(pages + batch.length + 1);
    }
    const results = await mapLimit(batch, PAGE_CONCURRENCY, async (p) =>
      parseWatchlistPage(await fetchHtml(`${WATCHLIST_BASE}page/${p}/`)),
    );
    for (const r of results) {
      pages++;
      if (r.skippedNonFilm)
        throw new Error("Watchlist contains non-film entries");
      if (r.total !== null && r.total !== first.total)
        throw new Error("Watchlist count changed during scrape");
      if (r.items.length === 0)
        throw new Error(
          "Watchlist page " + pages + " was empty before reaching total",
        );
      all.push(...r.items);
    }
  }
  const slugs = new Set(all.map((i) => i.slug));
  const ids = new Set(all.map((i) => i.film_id));
  if (
    all.length !== first.total ||
    slugs.size !== all.length ||
    ids.size !== all.length
  ) {
    throw new Error(
      `Watchlist scrape mismatch: parsed ${all.length}, unique slugs ${slugs.size}, reported ${first.total}`,
    );
  }
  return {
    items: all.map((it, i) => ({ ...it, position: i + 1 })),
    total: first.total,
    pages,
  };
}

const COUNTRY_MAP: Record<string, string> = {
  USA: "United States",
  UK: "United Kingdom",
  USSR: "Soviet Union",
};

const GENRE_MAP: Record<string, string> = {
  Action: "action film",
  Adventure: "adventure film",
  Animation: "animated film",
  Comedy: "comedy film",
  Crime: "crime film",
  Documentary: "documentary film",
  Drama: "drama film",
  Family: "family film",
  Fantasy: "fantasy film",
  History: "historical film",
  Horror: "horror film",
  Music: "musical film",
  Mystery: "mystery film",
  Romance: "romance film",
  "Science Fiction": "science fiction film",
  Thriller: "thriller film",
  War: "war film",
  Western: "western film",
  "TV Movie": "television film",
};

function languageName(code: string): string | null {
  try {
    const dn = new Intl.DisplayNames(["en"], { type: "language" });
    const n = dn.of(code);
    if (!n || n === code) return null;
    return n.charAt(0).toUpperCase() + n.slice(1);
  } catch {
    return null;
  }
}

function parseIsoDurationMinutes(d: string | undefined): number | null {
  if (!d) return null;
  const m = d.match(/^PT(?:(\d+)H)?(?:(\d+)M)?$/);
  if (!m) return null;
  const mins = (m[1] ? Number(m[1]) * 60 : 0) + (m[2] ? Number(m[2]) : 0);
  return mins > 0 ? mins : null;
}

function parseFilmPage(slug: string, html: string): FilmMeta {
  const canonical = `https://letterboxd.com/film/${slug}/`;
  const body = html.match(/<body[^>]*>/)?.[0] ?? "";
  const dataType = attr(body, "data-type");
  const tmdbType = attr(body, "data-tmdb-type");
  if (dataType !== "film" || (tmdbType !== null && tmdbType !== "movie")) {
    throw new Error(
      `${slug} is not a movie (data-type=${dataType}, tmdb-type=${tmdbType})`,
    );
  }
  const tmdbId = parsePositiveInt(attr(body, "data-tmdb-id") ?? "");

  let ld: Record<string, unknown> = {};
  const ldm = html.match(
    /<script type="application\/ld\+json">([\s\S]*?)<\/script>/,
  );
  if (ldm) {
    const raw = ldm[1]
      .replace(/\/\*\s*<!\[CDATA\[\s*\*\//g, "")
      .replace(/\/\*\s*\]\]>\s*\*\//g, "")
      .trim();
    ld = JSON.parse(raw);
  }
  if (ld["@type"] !== undefined && ld["@type"] !== "Movie")
    throw new Error(`${slug} JSON-LD type is ${String(ld["@type"])}`);
  const ldUrl = typeof ld["url"] === "string" ? (ld["url"] as string) : null;
  if (ldUrl && ldUrl !== canonical)
    throw new Error(`${slug} redirected to ${ldUrl}`);

  const imdb = html.match(/imdb\.com\/title\/(tt\d{7,9})/)?.[1] ?? null;
  const directors = Array.isArray(ld["director"])
    ? (ld["director"] as Array<{ name?: string }>)
        .map((d) => (d?.name ?? "").trim())
        .filter(Boolean)
    : [];
  const genresRaw = Array.isArray(ld["genre"])
    ? (ld["genre"] as unknown[]).map(String)
    : typeof ld["genre"] === "string"
      ? [ld["genre"] as string]
      : [];
  const genres = [
    ...new Set(
      genresRaw
        .map((g) => GENRE_MAP[g] ?? g.trim().toLowerCase())
        .filter(Boolean),
    ),
  ];
  const countries = Array.isArray(ld["countryOfOrigin"])
    ? (ld["countryOfOrigin"] as Array<{ name?: string }>)
        .map((c) => (c?.name ?? "").trim())
        .filter(Boolean)
        .map((c) => COUNTRY_MAP[c] ?? c)
    : [];
  const langs = Array.isArray(ld["inLanguage"])
    ? (ld["inLanguage"] as unknown[]).map(String)
    : typeof ld["inLanguage"] === "string"
      ? [ld["inLanguage"] as string]
      : [];
  const langNames = [
    ...new Set(langs.map(languageName).filter((x): x is string => !!x)),
  ];
  let runtime = parseIsoDurationMinutes(
    typeof ld["duration"] === "string" ? (ld["duration"] as string) : undefined,
  );
  if (runtime === null) {
    const rm = html.match(/(\d[\d,]*)&nbsp;mins/);
    runtime = rm ? parsePositiveInt(rm[1].replace(/,/g, "")) : null;
  }
  const image =
    typeof ld["image"] === "string" &&
    /^https:\/\//.test(ld["image"] as string) &&
    !(ld["image"] as string).includes("empty-poster")
      ? (ld["image"] as string)
      : null;
  const overview =
    typeof ld["description"] === "string"
      ? decodeEntities(ld["description"] as string) || null
      : null;
  const title =
    typeof ld["name"] === "string"
      ? decodeEntities(ld["name"] as string)
      : null;

  return {
    slug,
    url: canonical,
    title,
    tmdb_id: tmdbId,
    imdb_id: imdb,
    director: directors.length ? directors.join(", ") : null,
    genres,
    runtime_min: runtime,
    image_url: image,
    overview,
    country: countries.length ? [...new Set(countries)].join("; ") : null,
    language: langNames.length ? langNames.join("; ") : null,
  };
}

function normTitle(t: string): string {
  return t.normalize("NFKC").replace(/\s+/g, " ").trim().toLowerCase();
}

function looseTitle(t: string): string {
  return normTitle(t)
    .normalize("NFKD")
    .replace(/\p{M}+/gu, "")
    .replace(/&/g, "and")
    .replace(/[^\p{L}\p{N}]+/gu, "");
}

async function loadAllMovies(): Promise<MovieRow[]> {
  const rows: MovieRow[] = [];
  const size = 1000;
  for (let from = 0; ; from += size) {
    const { data, error } = await supabase
      .from("movies")
      .select(MOVIE_COLS)
      .order("id")
      .range(from, from + size - 1);
    if (error) throw error;
    rows.push(...((data ?? []) as MovieRow[]));
    if (!data || data.length < size) break;
  }
  return rows;
}

function isSparse(m: MovieRow): boolean {
  return (
    !m.letterboxd_url ||
    m.tmdb_id === null ||
    !m.imdb_id ||
    !m.director ||
    !(m.genres && m.genres.length) ||
    m.runtime_min === null ||
    !m.image_url ||
    !m.overview ||
    !m.country ||
    !m.language
  );
}

type Resolution = {
  item: WatchlistItem;
  movie: MovieRow | null;
  method: string | null;
  meta: FilmMeta | null;
  conflict: string | null;
};

async function handleWatchlist(
  _req: Request,
  started: number,
): Promise<Response> {
  const stats = {
    movies_created: 0,
    movies_enriched: 0,
    fields_filled: {} as Record<string, number>,
    film_pages_fetched: 0,
    matched_by: {} as Record<string, number>,
    conflicts: [] as string[],
    loose_title_warnings: [] as string[],
    enrich_errors: [] as string[],
  };

  const wl = await scrapeWatchlist();
  let movies = await loadAllMovies();

  const byLb = new Map<string, MovieRow>();
  const byTmdb = new Map<number, MovieRow>();
  const byImdb = new Map<string, MovieRow>();
  const byTitleYear = new Map<string, MovieRow[]>();
  const byLoose = new Map<string, MovieRow[]>();
  const indexMovie = (m: MovieRow) => {
    if (m.letterboxd_url) byLb.set(m.letterboxd_url, m);
    if (m.tmdb_id !== null) byTmdb.set(Number(m.tmdb_id), m);
    if (m.imdb_id) byImdb.set(m.imdb_id, m);
    const k = normTitle(m.title) + "|" + (m.release_year ?? "");
    byTitleYear.set(k, [...(byTitleYear.get(k) ?? []), m]);
    const lk = looseTitle(m.title);
    byLoose.set(lk, [...(byLoose.get(lk) ?? []), m]);
  };
  movies.forEach(indexMovie);

  const resolutions: Resolution[] = wl.items.map((item) => ({
    item,
    movie: null,
    method: null,
    meta: null,
    conflict: null,
  }));

  // Pass A: exact Letterboxd URL match (already linked)
  for (const r of resolutions) {
    const m = byLb.get(`https://letterboxd.com/film/${r.item.slug}/`);
    if (m) {
      r.movie = m;
      r.method = "letterboxd_url";
    }
  }

  // Decide which film pages to fetch: unmatched items (need IDs for strict matching) + matched but sparse movies
  const needPage = resolutions.filter((r) => !r.movie || isSparse(r.movie));
  const fetched = new Map<string, FilmMeta>();
  await mapLimit(needPage, FILM_CONCURRENCY, async (r) => {
    if (Date.now() - started > TIME_BUDGET_MS)
      throw new Error("Time budget exceeded while fetching film pages");
    try {
      const html = await fetchHtml(
        `https://letterboxd.com/film/${r.item.slug}/`,
      );
      const meta = parseFilmPage(r.item.slug, html);
      fetched.set(r.item.slug, meta);
      stats.film_pages_fetched++;
    } catch (e) {
      const msg = e instanceof Error ? e.message : String(e);
      if (!r.movie)
        throw new Error(
          "Cannot resolve unmatched watchlist film " + r.item.slug + ": " + msg,
        );
      stats.enrich_errors.push(r.item.slug + ": " + msg);
    }
  });

  const claimed = new Map<string, string>(); // movie id -> slug

  for (const r of resolutions) {
    const meta = fetched.get(r.item.slug) ?? null;
    r.meta = meta;
    if (r.movie) continue;
    const cands = new Map<string, { m: MovieRow; method: string }>();
    const add = (m: MovieRow | undefined, method: string) => {
      if (!m) return;
      if (!cands.has(m.id)) cands.set(m.id, { m, method });
    };
    if (meta?.tmdb_id) add(byTmdb.get(meta.tmdb_id), "tmdb_id");
    if (meta?.imdb_id) add(byImdb.get(meta.imdb_id), "imdb_id");
    const ty =
      byTitleYear.get(normTitle(r.item.title) + "|" + (r.item.year ?? "")) ??
      [];
    if (ty.length === 1) add(ty[0], "title_year");
    if (ty.length > 1) {
      r.conflict = `${r.item.slug}: multiple movies titled "${r.item.title}" (${r.item.year})`;
      continue;
    }
    if (r.item.year !== null) {
      const noYear = byTitleYear.get(normTitle(r.item.title) + "|") ?? [];
      if (noYear.length === 1) add(noYear[0], "title_no_year");
    }
    if (cands.size > 1) {
      r.conflict =
        `${r.item.slug}: identifiers point to different movies: ` +
        [...cands.values()].map((c) => c.method + "=" + c.m.title).join(", ");
      continue;
    }
    if (cands.size === 1) {
      const { m, method } = [...cands.values()][0];
      // Identifier disagreement checks
      if (
        m.letterboxd_url &&
        m.letterboxd_url !== `https://letterboxd.com/film/${r.item.slug}/`
      ) {
        r.conflict = `${r.item.slug}: candidate "${m.title}" already linked to ${m.letterboxd_url}`;
        continue;
      }
      if (
        meta?.tmdb_id &&
        m.tmdb_id !== null &&
        Number(m.tmdb_id) !== meta.tmdb_id
      ) {
        r.conflict = `${r.item.slug}: candidate "${m.title}" has tmdb_id ${m.tmdb_id}, Letterboxd says ${meta.tmdb_id}`;
        continue;
      }
      if (meta?.imdb_id && m.imdb_id && m.imdb_id !== meta.imdb_id) {
        r.conflict = `${r.item.slug}: candidate "${m.title}" has imdb_id ${m.imdb_id}, Letterboxd says ${meta.imdb_id}`;
        continue;
      }
      if (
        m.release_year !== null &&
        r.item.year !== null &&
        m.release_year !== r.item.year &&
        method !== "tmdb_id" &&
        method !== "imdb_id"
      ) {
        r.conflict = `${r.item.slug}: year mismatch`;
        continue;
      }
      r.movie = m;
      r.method = method;
      continue;
    }
    // No strict match: warn about loose title matches (possible duplicates) but do not merge on fuzzy evidence
    const loose = (byLoose.get(looseTitle(r.item.title)) ?? []).filter(
      (m) =>
        m.release_year === null ||
        r.item.year === null ||
        Math.abs(m.release_year - r.item.year) <= 1,
    );
    if (loose.length) {
      stats.loose_title_warnings.push(
        `${r.item.slug}: similar existing movie(s) ` +
          loose.map((m) => `"${m.title}" (${m.release_year})`).join(", "),
      );
    }
  }

  for (const r of resolutions) if (r.conflict) stats.conflicts.push(r.conflict);
  if (stats.conflicts.length) {
    return Response.json(
      {
        ok: false,
        error: "Watchlist matching conflicts; nothing written",
        conflicts: stats.conflicts,
      },
      { status: 500 },
    );
  }
  for (const r of resolutions) {
    if (!r.movie) continue;
    const prev = claimed.get(r.movie.id);
    if (prev) {
      return Response.json(
        {
          ok: false,
          error: `Movies match collision: ${prev} and ${r.item.slug} both resolve to ${r.movie.title}`,
        },
        { status: 500 },
      );
    }
    claimed.set(r.movie.id, r.item.slug);
  }

  // Create missing movies with full metadata
  for (const r of resolutions) {
    if (r.movie) continue;
    const meta = r.meta;
    if (!meta)
      throw new Error("Missing film metadata for new movie " + r.item.slug);
    const title = meta.title ?? r.item.title;
    const insertRow: Record<string, unknown> = {
      title,
      release_year: r.item.year,
      tmdb_id: meta.tmdb_id,
      imdb_id: meta.imdb_id,
      letterboxd_url: meta.url,
      director: meta.director,
      genres: meta.genres,
      runtime_min: meta.runtime_min,
      image_url: meta.image_url,
      overview: meta.overview,
      country: meta.country,
      language: meta.language,
      confidence: meta.tmdb_id || meta.imdb_id ? "high" : "medium",
      match_method: "letterboxd_watchlist_film_page",
    };
    const { data, error } = await supabase
      .from("movies")
      .insert(insertRow)
      .select(MOVIE_COLS)
      .single();
    if (error || !data) {
      // Unique violation: re-read and match strictly instead of failing blindly
      if (error?.code === "23505") {
        movies = await loadAllMovies();
        const again = movies.find(
          (m) =>
            m.letterboxd_url === meta.url ||
            (meta.tmdb_id !== null && Number(m.tmdb_id) === meta.tmdb_id) ||
            (meta.imdb_id !== null && m.imdb_id === meta.imdb_id) ||
            (m.title === title && m.release_year === r.item.year),
        );
        if (again && !claimed.has(again.id)) {
          r.movie = again;
          r.method = "unique_retry";
          claimed.set(again.id, r.item.slug);
          continue;
        }
      }
      throw new Error(
        "Insert movie failed for " +
          r.item.slug +
          ": " +
          (error?.message ?? "unknown"),
      );
    }
    const created = data as MovieRow;
    r.movie = created;
    r.method = "created";
    claimed.set(created.id, r.item.slug);
    indexMovie(created);
    stats.movies_created++;
  }

  // Enrich sparse existing movies: fill only empty fields, never overwrite
  for (const r of resolutions) {
    if (!r.movie || r.method === "created") continue;
    const m = r.movie;
    const meta = r.meta;
    const patch: Record<string, unknown> = {};
    const url = `https://letterboxd.com/film/${r.item.slug}/`;
    if (!m.letterboxd_url) {
      const owner = byLb.get(url);
      if (!owner || owner.id === m.id) patch.letterboxd_url = url;
    }
    if (meta) {
      if (
        m.tmdb_id === null &&
        meta.tmdb_id !== null &&
        !byTmdb.has(meta.tmdb_id)
      )
        patch.tmdb_id = meta.tmdb_id;
      if (!m.imdb_id && meta.imdb_id && !byImdb.has(meta.imdb_id))
        patch.imdb_id = meta.imdb_id;
      if (!m.director && meta.director) patch.director = meta.director;
      if (!(m.genres && m.genres.length) && meta.genres.length)
        patch.genres = meta.genres;
      if (m.runtime_min === null && meta.runtime_min !== null)
        patch.runtime_min = meta.runtime_min;
      if (!m.image_url && meta.image_url) patch.image_url = meta.image_url;
      if (!m.overview && meta.overview) patch.overview = meta.overview;
      if (!m.country && meta.country) patch.country = meta.country;
      if (!m.language && meta.language) patch.language = meta.language;
      if (m.release_year === null && r.item.year !== null)
        patch.release_year = r.item.year;
    }
    if (Object.keys(patch).length === 0) continue;
    const { error } = await supabase
      .from("movies")
      .update(patch)
      .eq("id", m.id);
    if (error) {
      stats.enrich_errors.push(
        r.item.slug + ": update failed: " + error.message,
      );
      continue;
    }
    stats.movies_enriched++;
    for (const k of Object.keys(patch))
      stats.fields_filled[k] = (stats.fields_filled[k] ?? 0) + 1;
    Object.assign(m, patch);
    indexMovie(m);
  }

  for (const r of resolutions) {
    const key = r.method ?? "unresolved";
    stats.matched_by[key] = (stats.matched_by[key] ?? 0) + 1;
  }
  if (resolutions.some((r) => !r.movie))
    throw new Error("Some watchlist items unresolved");

  const payload = resolutions.map((r) => ({
    movie_id: r.movie!.id,
    slug: r.item.slug,
    film_id: r.item.film_id,
    position: r.item.position,
  }));
  const { data: mirror, error: rpcErr } = await supabase.rpc(
    "sync_letterboxd_watchlist",
    {
      p_account_id: LB_ACCOUNT_ID,
      p_items: payload,
      p_expected_total: wl.total,
    },
  );
  if (rpcErr)
    throw new Error("sync_letterboxd_watchlist failed: " + rpcErr.message);

  return Response.json({
    ok: true,
    mode: "watchlist",
    watchlist_total: wl.total,
    pages: wl.pages,
    ...stats,
    mirror,
    elapsed_ms: Date.now() - started,
  });
}

Deno.serve(async (req: Request) => {
  const started = Date.now();
  if (req.method !== "POST") return new Response("POST only", { status: 405 });
  if (!authorized(req))
    return Response.json({ ok: false, error: "Unauthorized" }, { status: 401 });
  let body: Record<string, unknown> = {};
  try {
    body = await req.json().catch(() => ({}));
  } catch {
    body = {};
  }
  const isWatchlist =
    body?.mode === "watchlist" || body?.entity_type === "watchlist";
  if (isWatchlist) {
    try {
      return await handleWatchlist(req, started);
    } catch (e) {
      const msg =
        e instanceof Error
          ? e.message
          : typeof e === "object" && e !== null
            ? JSON.stringify(e)
            : String(e);
      return Response.json(
        { ok: false, mode: "watchlist", error: msg },
        { status: 500 },
      );
    }
  }
  return await handleDiary(
    new Request(req.url, {
      method: "POST",
      headers: req.headers,
      body: JSON.stringify(body),
    }),
  );
});
