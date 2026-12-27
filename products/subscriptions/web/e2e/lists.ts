export const sections = [
  { slug: "home", title: "Home", lists: ["Latest"], tables: ["books"] },
  {
    slug: "profiles",
    title: "Profiles",
    lists: ["Collection", "Game profiles"],
    tables: ["books"],
  },
  {
    slug: "games",
    title: "Games",
    lists: ["Wishlist"],
    tables: ["game_wishlist"],
  },
  {
    slug: "music",
    title: "Music",
    lists: ["Artists", "Tracks"],
    tables: ["listening_history"],
  },
];

export const rows = [
  {
    position: 1,
    game: "A game with quite a long name",
    store: "Steam",
    released_on: "2027-01-14",
    price_nok: 999,
  },
  {
    position: 2,
    game: "Racing",
    store: "PlayStation",
    released_on: "2027-09-30",
    price_nok: 12_990,
  },
  {
    position: 3,
    game: "Unpriced",
    store: null,
    released_on: null,
    price_nok: null,
  },
];

/** An answer from `read_list` with a column of most kinds, sums and a note. */
export const list = {
  title: "Wishlist",
  picture: null,
  shape: "list",
  columns: [
    { name: "game", label: "Game", kind: "text" },
    { name: "store", label: "Store", kind: "text" },
    { name: "released_on", label: "Released", kind: "date" },
    { name: "price_nok", label: "Price", kind: "money" },
  ],
  rows,
  totals: {
    columns: [
      { name: "sale_nok", label: "Total on sale", kind: "money" },
      { name: "total_nok", label: "Total price", kind: "money" },
    ],
    rows: [{ position: 1, sale_nok: 1234, total_nok: 14_808 }],
  },
  notes: ["1 of 3 not in the total"],
  choice: null,
};

/** An answer from `read_list` with a choice. */
export const ranking = {
  title: "Artists",
  picture: "square",
  shape: "ranking",
  columns: [
    { name: "artist", label: "Artist", kind: "text" },
    { name: "plays", label: "Plays", kind: "number" },
  ],
  rows: [
    {
      position: 1,
      artist: "An artist with quite a long name",
      plays: 12_345,
      artist_link: "artist/00000000-0000-0000-0000-000000000001",
      square_image: "https://images.test/square.svg",
    },
    { position: 2, artist: "Second", plays: 67 },
  ],
  totals: null,
  notes: [],
  choice: {
    label: "Period",
    value: "last_30_days",
    options: [
      { value: "last_30_days", label: "Last 30 days" },
      { value: "all_time", label: "All time" },
      { value: "2026", label: "2026" },
    ],
  },
};

/** What `read_shelves` answers for the profiles. */
export const profiles = [
  {
    ...list,
    title: "Collection",
    columns: [
      { name: "name", label: "Name", kind: "text" },
      { name: "amount", label: "Amount", kind: "number" },
    ],
    rows: [
      {
        position: 1,
        name: "Plays",
        amount: 150_511,
        section_link: "music/tracks",
      },
      {
        position: 2,
        name: "Artists",
        amount: 6938,
        section_link: "music/artists",
      },
      {
        position: 3,
        name: "Games",
        amount: 555,
        section_link: "games/library",
      },
      // Hidden, so not among the sections.
      { position: 4, name: "Books", amount: 32, section_link: "books" },
    ],
    totals: null,
    notes: [],
  },
  { ...ranking, title: "Game profiles", choice: null },
];

const service = {
  source_id: "00000000-0000-0000-0000-000000000004",
  brings: "Something with quite a long description of all that it brings",
  is_on: true,
  is_connected: true,
  connected_as: null,
  signs_in_with: null,
  needs_app: false,
  asks_for_key: false,
  key_page: null,
  can_switch: true,
  can_fetch: true,
  last_fetched_at: "2026-12-20T10:00:00Z",
  last_error: null,
};

/** One service of each kind, in the order the database has them. */
export const services = [
  {
    ...service,
    source_key: "steam",
    medium: "Games",
    name: "Steam",
    status: "Working",
    signs_in_with: "steam",
    connected_as: "Someone",
  },
  {
    ...service,
    source_key: "discogs",
    medium: "Music",
    name: "Discogs",
    status: "Failing",
    asks_for_key: true,
    key_page: "https://keys.test/",
    last_error: "The key is not valid",
  },
  {
    ...service,
    source_key: "trakt",
    medium: "Film and TV",
    name: "Trakt",
    status: "Not connected",
    is_connected: false,
    signs_in_with: "trakt",
    needs_app: true,
    can_fetch: false,
    last_fetched_at: null,
  },
  {
    ...service,
    source_key: "youtube",
    medium: "YouTube",
    name: "YouTube",
    status: "Not connected",
    is_connected: false,
    signs_in_with: "google",
    can_fetch: false,
    last_fetched_at: null,
  },
  {
    ...service,
    source_key: "wikidata",
    medium: "Games",
    name: "Wikidata",
    status: "Off",
    is_on: false,
    can_fetch: false,
  },
];

export const sectionChoices = [
  { slug: "music", title: "Music" },
  { slug: "books", title: "Books" },
];

const IMAGE = "https://images.test/square.svg";

/** One list of each form of its own, and shares as rings. */
export const looks = [
  {
    ...ranking,
    title: "Books",
    picture: "poster",
    shape: "list",
    choice: null,
    columns: [
      { name: "book", label: "Book", kind: "text" },
      { name: "read_pct", label: "Read", kind: "percent" },
    ],
    rows: [
      {
        position: 1,
        book: "First book",
        book_link: "book/00000000-0000-0000-0000-000000000005",
        read_pct: 40,
        poster_image: IMAGE,
      },
      { position: 2, book: "Second book", read_pct: 100, poster_image: IMAGE },
      { position: 3, book: "A book without a picture", read_pct: null },
    ],
  },
  {
    ...ranking,
    title: "Videos",
    picture: "wide",
    shape: "list",
    choice: null,
    rows: [
      {
        position: 1,
        artist: "A video",
        artist_link: "https://example.com",
        plays: 3,
        wide_image: IMAGE,
      },
    ],
  },
];

export const diary = {
  ...ranking,
  title: "Updates",
  shape: "list",
  choice: null,
  columns: [
    { name: "title", label: "Title", kind: "text" },
    { name: "what", label: "What", kind: "text" },
    { name: "noticed_on", label: "Noticed", kind: "date" },
  ],
  rows: [
    {
      position: 1,
      title: "Four new films",
      what: "Film",
      noticed_on: "2026-12-20",
      images: [IMAGE, IMAGE, IMAGE, IMAGE],
    },
    {
      position: 2,
      title: "Two new books",
      what: "Book",
      noticed_on: "2026-12-20",
      images: [IMAGE, IMAGE],
    },
    { position: 3, title: "A game", what: "Game", noticed_on: "2026-12-19" },
  ],
};

/** What `read_shelves` answers for both sections. */
export const shelves = [ranking, list];

export const recordTypes = [{ name: "artist", tables: ["artists"] }];

/** An answer from `read_record`, with every part a page can have. */
export const record = {
  picture: "square",
  columns: [
    { name: "name", label: "Artist", kind: "text" },
    { name: "country", label: "Country", kind: "text" },
    { name: "company", label: "Company", kind: "text" },
    { name: "site", label: "Site", kind: "text" },
    { name: "plays", label: "Plays", kind: "number" },
  ],
  row: {
    position: 1,
    name: "An artist with quite a long name",
    country: null,
    company: "A company",
    company_link: "company/00000000-0000-0000-0000-000000000002",
    site: "example.com",
    site_link: "https://example.com",
    plays: 12_345,
    description: "What there is to say about the artist, in a few sentences.",
    square_image: "https://images.test/square.svg",
  },
  lists: [
    {
      ...ranking,
      title: "Albums",
      picture: "square",
      choice: null,
      columns: [
        { name: "album", label: "Album", kind: "text" },
        { name: "plays", label: "Plays", kind: "number" },
      ],
      rows: [
        {
          position: 1,
          album: "First album",
          album_link: "album/00000000-0000-0000-0000-000000000003",
          plays: 12,
        },
      ],
    },
  ],
};
