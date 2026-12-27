/**
 * What each kind of value and each shape of list means for the screen.
 *
 * The database says what something is, this says how it is treated, and each
 * platform draws it with its own controls. Swift is generated from this file.
 */

interface KindRules {
  /** Compared by size, so the digits line up at the end of a column. */
  readonly isAmount: boolean;
  /** Its unit says what it is, so it can end a row without a label. */
  readonly hasUnit: boolean;
  /** Needs its label when it stands in a line of details. */
  readonly needsLabel: boolean;
  /** The most decimals shown. */
  readonly decimals: number;
}

interface ShapeRules {
  /** The position is part of the answer, so it is shown and the order fixed. */
  readonly isRanked: boolean;
}

/** The proportions of a frame. A picture fills it, so a row is even. */
interface PictureRules {
  readonly width: number;
  readonly height: number;
}

const word = { isAmount: false, hasUnit: false, decimals: 0 } as const;
const amount = { isAmount: true, needsLabel: true } as const;

export const KINDS = {
  text: { ...word, needsLabel: false },
  date: { ...word, needsLabel: true },
  number: { ...amount, hasUnit: false, decimals: 1 },
  percent: { ...amount, hasUnit: true, decimals: 0 },
  money: { ...amount, hasUnit: true, decimals: 0 },
} as const satisfies Record<string, KindRules>;

export const SHAPES = {
  list: { isRanked: false },
  ranking: { isRanked: true },
} as const satisfies Record<string, ShapeRules>;

export const PICTURES = {
  poster: { width: 2, height: 3 },
  square: { width: 1, height: 1 },
  wide: { width: 16, height: 9 },
} as const satisfies Record<string, PictureRules>;

/** Lucide's name on the web, and the SF Symbol that means the same on Apple's. */
export const ICONS = {
  "audio-lines": "waveform",
  ban: "nosign",
  book: "book.closed",
  bookmark: "bookmark",
  "circle-check": "checkmark.circle",
  "circle-minus": "minus.circle",
  "circle-user": "person.crop.circle",
  clapperboard: "movieclapper",
  clock: "clock",
  "credit-card": "creditcard",
  database: "cylinder.split.1x2",
  eye: "eye",
  film: "film",
  "gamepad-2": "gamecontroller",
  gift: "gift",
  heart: "heart",
  house: "house",
  layers: "square.stack",
  library: "books.vertical",
  list: "list.bullet",
  "list-music": "music.note.list",
  "lock-open": "lock.open",
  mic: "mic",
  "mic-vocal": "music.mic",
  "eighth-notes": "music.note",
  play: "play",
  plug: "powerplug",
  "rotate-ccw-clock": "clock.arrow.circlepath",
  settings: "gearshape",
  "square-play": "play.rectangle",
  star: "star",
  "thumbs-down": "hand.thumbsdown",
  "triangle-exclamation-point": "exclamationmark.triangle",
  trophy: "trophy",
  tv: "tv",
  "user-plus": "person.badge.plus",
  users: "person.2",
} as const satisfies Record<string, string>;

export type Icon = keyof typeof ICONS;

/** Instead of the label, and a unit where the icon leaves it open. */
interface Mark {
  readonly icon: Icon;
  readonly unit?: string;
}

/**
 * The columns an icon says as clearly as the word does, by their name in the
 * database. A column that is not here keeps its label.
 */
export const COLUMN_MARKS: Readonly<Record<string, Mark>> = {
  achievements_pct: { icon: "trophy" },
  hours_played: { icon: "clock", unit: "h" },
  minutes: { icon: "clock", unit: "min" },
  plays: { icon: "play" },
  rating_of_five: { icon: "star" },
  subscribers: { icon: "users" },
  views: { icon: "eye" },
};

/** Words from a fixed set, which an icon can say on a row without columns. */
export const VALUE_MARKS: Readonly<
  Record<string, Readonly<Record<string, Icon>>>
> = {
  ownership: { Owned: "circle-check" },
  status: { "On watchlist": "bookmark", Watched: "circle-check" },
  verdict: { Disliked: "thumbs-down", Favourite: "heart", "Not again": "ban" },
  // What happened, by what it happened to. A price or a date has to be read.
  what: {
    "Achievement unlocked": "trophy",
    "Added to the library": "library",
    "Added to the watchlist": "bookmark",
    "Added to the wishlist": "gift",
    "Book added": "book",
    "Channel added": "users",
    "Channel suggested": "user-plus",
    "Listened to": "eighth-notes",
    "New video": "square-play",
    Played: "gamepad-2",
    "Podcast added": "mic",
    "Subscription added": "credit-card",
    Watched: "clapperboard",
  },
};

/** By the section's slug in the database. A new one is a list until it is here. */
export const SECTION_ICONS: Readonly<Record<string, Icon>> = {
  books: "book",
  "film-and-tv": "clapperboard",
  games: "gamepad-2",
  home: "house",
  music: "list-music",
  podcasts: "mic",
  profiles: "circle-user",
  services: "plug",
  settings: "settings",
  subscriptions: "credit-card",
  updates: "rotate-ccw-clock",
  youtube: "square-play",
};

/** By the list's title in the database, where a section has more than one. */
export const LIST_ICONS: Readonly<Record<string, Icon>> = {
  Achievements: "trophy",
  "All achievements": "trophy",
  Artists: "mic-vocal",
  Channels: "users",
  Collection: "layers",
  Episodes: "audio-lines",
  Films: "film",
  "Game profiles": "gamepad-2",
  Latest: "clock",
  Library: "library",
  Liked: "heart",
  Series: "tv",
  Suggested: "user-plus",
  Tracks: "eighth-notes",
  Videos: "play",
  Watchlist: "bookmark",
  Wishlist: "gift",
};

/** How it goes with a service, by the status in the database. */
export const SERVICE_ICONS: Readonly<Record<string, Icon>> = {
  Failing: "triangle-exclamation-point",
  "Not connected": "plug",
  Off: "circle-minus",
  On: "clock",
  Working: "circle-check",
};

/** A list whose things have a form of their own. The rest are plain shelves. */
export const LIST_LOOKS = {
  /** Every cover in its own proportions, standing on a board. */
  Books: "bookshelf",
  /** One at a time, because the picture is what is chosen by. */
  Videos: "large",
  /** A heading for each day, with the date said once. */
  Updates: "diary",
} as const satisfies Record<string, "bookshelf" | "large" | "diary">;

/**
 * The colour of a picture behind the page about it. The picture gives the hue,
 * and a grey gives the lightness (the blend mode `color`), so no picture takes
 * the contrast from the text. `tone.test.ts` measures every colour there is.
 */
export const TONE = {
  /** Times the size of body text. */
  blur: 4,
  /** The grey, and how much of the picture's own saturation, from 0 to 1. */
  light: { grey: 0.9, saturation: 1 },
  dark: { grey: 0.1, saturation: 0.45 },
} as const;

export type Look = (typeof LIST_LOOKS)[keyof typeof LIST_LOOKS];
export type Kind = keyof typeof KINDS;
export type Shape = keyof typeof SHAPES;
export type Picture = keyof typeof PICTURES;
