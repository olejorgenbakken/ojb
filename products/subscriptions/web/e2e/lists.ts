export const sections = [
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
  shape: "ranking",
  columns: [
    { name: "artist", label: "Artist", kind: "text" },
    { name: "plays", label: "Plays", kind: "number" },
  ],
  rows: [
    { position: 1, artist: "An artist with quite a long name", plays: 12_345 },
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
