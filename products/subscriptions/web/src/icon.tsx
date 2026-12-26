import type { Icon as Meaning } from "@ojb/tokens/data";
import ArrowDown from "lucide-solid/icons/arrow-down";
import ArrowUp from "lucide-solid/icons/arrow-up";
import ArrowUpDown from "lucide-solid/icons/arrow-up-down";
import ArrowUpRight from "lucide-solid/icons/arrow-up-right";
import Ban from "lucide-solid/icons/ban";
import Bell from "lucide-solid/icons/bell";
import BellOff from "lucide-solid/icons/bell-off";
import Book from "lucide-solid/icons/book";
import Bookmark from "lucide-solid/icons/bookmark";
import CircleCheck from "lucide-solid/icons/circle-check";
import Clapperboard from "lucide-solid/icons/clapperboard";
import Clock from "lucide-solid/icons/clock";
import CreditCard from "lucide-solid/icons/credit-card";
import Eye from "lucide-solid/icons/eye";
import Gamepad2 from "lucide-solid/icons/gamepad-2";
import Heart from "lucide-solid/icons/heart";
import House from "lucide-solid/icons/house";
import LayoutGrid from "lucide-solid/icons/layout-grid";
import List from "lucide-solid/icons/list";
import ListFilter from "lucide-solid/icons/list-filter";
import ListMusic from "lucide-solid/icons/list-music";
import LogOut from "lucide-solid/icons/log-out";
import Mic from "lucide-solid/icons/mic";
import Play from "lucide-solid/icons/play";
import RotateCcwClock from "lucide-solid/icons/rotate-ccw-clock";
import Search from "lucide-solid/icons/search";
import SquarePlay from "lucide-solid/icons/square-play";
import Star from "lucide-solid/icons/star";
import ThumbsDown from "lucide-solid/icons/thumbs-down";
import Trophy from "lucide-solid/icons/trophy";
import Users from "lucide-solid/icons/users";
import { Show } from "solid-js";
import { Dynamic } from "solid-js/web";

/** What data means, by the names in the tokens. */
const MEANINGS = {
  ban: Ban,
  book: Book,
  bookmark: Bookmark,
  "circle-check": CircleCheck,
  clapperboard: Clapperboard,
  clock: Clock,
  "credit-card": CreditCard,
  eye: Eye,
  "gamepad-2": Gamepad2,
  heart: Heart,
  house: House,
  list: List,
  "list-music": ListMusic,
  mic: Mic,
  play: Play,
  "rotate-ccw-clock": RotateCcwClock,
  "square-play": SquarePlay,
  star: Star,
  "thumbs-down": ThumbsDown,
  trophy: Trophy,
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
  "layout-grid": LayoutGrid,
  "list-filter": ListFilter,
  "log-out": LogOut,
  search: Search,
};

const GLYPHS = { ...MEANINGS, ...ACTIONS };
type Name = keyof typeof GLYPHS;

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
  onClick: () => void;
}) {
  return (
    <button
      type="button"
      aria-label={props.label}
      title={props.label}
      onClick={() => {
        props.onClick();
      }}
    >
      <Icon name={props.name} />
    </button>
  );
}
