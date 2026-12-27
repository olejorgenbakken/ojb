import type { Icon as Meaning } from "@ojb/tokens/data";
import ArrowDown from "lucide-solid/icons/arrow-down";
import ArrowUp from "lucide-solid/icons/arrow-up";
import ArrowUpDown from "lucide-solid/icons/arrow-up-down";
import ArrowUpRight from "lucide-solid/icons/arrow-up-right";
import AudioLines from "lucide-solid/icons/audio-lines";
import Ban from "lucide-solid/icons/ban";
import Bell from "lucide-solid/icons/bell";
import BellOff from "lucide-solid/icons/bell-off";
import Book from "lucide-solid/icons/book";
import Bookmark from "lucide-solid/icons/bookmark";
import ChevronDown from "lucide-solid/icons/chevron-down";
import ChevronLeft from "lucide-solid/icons/chevron-left";
import ChevronRight from "lucide-solid/icons/chevron-right";
import CircleCheck from "lucide-solid/icons/circle-check";
import CircleMinus from "lucide-solid/icons/circle-minus";
import CircleUser from "lucide-solid/icons/circle-user";
import Clapperboard from "lucide-solid/icons/clapperboard";
import Clock from "lucide-solid/icons/clock";
import CreditCard from "lucide-solid/icons/credit-card";
import Database from "lucide-solid/icons/database";
import Eye from "lucide-solid/icons/eye";
import Film from "lucide-solid/icons/film";
import Gamepad2 from "lucide-solid/icons/gamepad-2";
import Gift from "lucide-solid/icons/gift";
import Heart from "lucide-solid/icons/heart";
import House from "lucide-solid/icons/house";
import LayoutGrid from "lucide-solid/icons/layout-grid";
import Library from "lucide-solid/icons/library";
import List from "lucide-solid/icons/list";
import ListFilter from "lucide-solid/icons/list-filter";
import ListMusic from "lucide-solid/icons/list-music";
import LockOpen from "lucide-solid/icons/lock-open";
import LogOut from "lucide-solid/icons/log-out";
import Menu from "lucide-solid/icons/menu";
import Mic from "lucide-solid/icons/mic";
import MicVocal from "lucide-solid/icons/mic-vocal";
import EighthNotes from "lucide-solid/icons/eighth-notes";
import Layers from "lucide-solid/icons/layers";
import Play from "lucide-solid/icons/play";
import Plug from "lucide-solid/icons/plug";
import RefreshCw from "lucide-solid/icons/refresh-cw";
import RotateCcwClock from "lucide-solid/icons/rotate-ccw-clock";
import Search from "lucide-solid/icons/search";
import Settings from "lucide-solid/icons/settings";
import SquarePlay from "lucide-solid/icons/square-play";
import Star from "lucide-solid/icons/star";
import ThumbsDown from "lucide-solid/icons/thumbs-down";
import TriangleExclamationPoint from "lucide-solid/icons/triangle-exclamation-point";
import Trophy from "lucide-solid/icons/trophy";
import Tv from "lucide-solid/icons/tv";
import Unplug from "lucide-solid/icons/unplug";
import UserPlus from "lucide-solid/icons/user-plus";
import Users from "lucide-solid/icons/users";
import X from "lucide-solid/icons/x";
import { Show } from "solid-js";
import { Dynamic } from "solid-js/web";

/** What data means, by the names in the tokens. */
const MEANINGS = {
  "audio-lines": AudioLines,
  ban: Ban,
  book: Book,
  bookmark: Bookmark,
  "circle-check": CircleCheck,
  "circle-minus": CircleMinus,
  "circle-user": CircleUser,
  clapperboard: Clapperboard,
  clock: Clock,
  "credit-card": CreditCard,
  database: Database,
  eye: Eye,
  film: Film,
  "gamepad-2": Gamepad2,
  gift: Gift,
  heart: Heart,
  house: House,
  layers: Layers,
  library: Library,
  list: List,
  "list-music": ListMusic,
  "lock-open": LockOpen,
  mic: Mic,
  "mic-vocal": MicVocal,
  "eighth-notes": EighthNotes,
  play: Play,
  plug: Plug,
  "rotate-ccw-clock": RotateCcwClock,
  settings: Settings,
  "square-play": SquarePlay,
  star: Star,
  "thumbs-down": ThumbsDown,
  "triangle-exclamation-point": TriangleExclamationPoint,
  trophy: Trophy,
  tv: Tv,
  "user-plus": UserPlus,
  users: Users,
} satisfies Record<Meaning, typeof Book>;

/** What a control does. */
const ACTIONS = {
  "arrow-down": ArrowDown,
  "arrow-up": ArrowUp,
  "arrow-up-down": ArrowUpDown,
  "arrow-up-right": ArrowUpRight,
  bell: Bell,
  "bell-off": BellOff,
  "chevron-down": ChevronDown,
  "chevron-left": ChevronLeft,
  "chevron-right": ChevronRight,
  "layout-grid": LayoutGrid,
  "list-filter": ListFilter,
  "log-out": LogOut,
  menu: Menu,
  "refresh-cw": RefreshCw,
  search: Search,
  unplug: Unplug,
  x: X,
};

const GLYPHS = { ...MEANINGS, ...ACTIONS };
export type Name = keyof typeof GLYPHS;

/** With a label where it stands instead of the word, and without beside it. */
export function Icon(props: { name: Name; label?: string }) {
  return (
    <Show
      when={props.label}
      fallback={<Dynamic component={GLYPHS[props.name]} aria-hidden="true" />}
    >
      {(label) => (
        <Dynamic
          component={GLYPHS[props.name]}
          // An <img> would not take the colour of the text.
          // oxlint-disable-next-line jsx-a11y/prefer-tag-over-role
          role="img"
          aria-label={label()}
        />
      )}
    </Show>
  );
}

/** The label is its name, and is shown when the pointer rests on it. */
export function IconButton(props: {
  name: Name;
  label: string;
  isDisabled?: boolean;
  onClick: () => void;
}) {
  return (
    <button
      type="button"
      aria-label={props.label}
      title={props.label}
      disabled={props.isDisabled === true}
      onClick={() => {
        props.onClick();
      }}
    >
      <Icon name={props.name} />
    </button>
  );
}
