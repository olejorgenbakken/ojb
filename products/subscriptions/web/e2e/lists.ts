export const sections = [
  { slug: "home", title: "Home", lists: ["Latest"], tables: ["books"] },
  {
    slug: "profiles",
    title: "Profiles",
    lists: ["Sources", "Game profiles"],
    tables: ["books"],
  },
  {
    slug: "subscriptions",
    title: "Subscriptions",
    lists: ["Subscriptions"],
    tables: ["subscriptions"],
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
    service: "Internet provider with a long name",
    plan: "Fibre 500",
    renews_on: "2027-01-14",
    price_nok: 999,
  },
  {
    position: 2,
    service: "Music",
    plan: "Family",
    renews_on: "2027-09-30",
    price_nok: 12_990,
  },
  {
    position: 3,
    service: "Storage",
    plan: null,
    renews_on: null,
    price_nok: null,
  },
];

/** An answer from `read_list` with a column of most kinds, sums and a note. */
export const list = {
  title: "Subscriptions",
  picture: null,
  shape: "list",
  columns: [
    { name: "service", label: "Service", kind: "text" },
    { name: "plan", label: "Plan", kind: "text" },
    { name: "renews_on", label: "Renews", kind: "date" },
    { name: "price_nok", label: "Price", kind: "money" },
  ],
  rows,
  totals: {
    columns: [
      { name: "month_nok", label: "Total per month", kind: "money" },
      { name: "year_nok", label: "Total per year", kind: "money" },
    ],
    rows: [{ position: 1, month_nok: 1234, year_nok: 14_808 }],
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
    title: "Sources",
    columns: [
      { name: "source", label: "Source", kind: "text" },
      { name: "status", label: "Status", kind: "text" },
      { name: "last_fetched_on", label: "Last fetched", kind: "date" },
    ],
    rows: [
      {
        position: 1,
        source: "A source with a long name",
        status: "Failing",
        last_fetched_on: "2026-12-20",
        source_link: "source/00000000-0000-0000-0000-000000000004",
      },
      { position: 2, source: "Another", status: "Working" },
    ],
    totals: null,
    notes: [],
  },
  { ...ranking, title: "Game profiles", choice: null },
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
