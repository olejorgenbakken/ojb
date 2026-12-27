import { createSignal } from "solid-js";

/**
 * What is chosen for this browser only. `entry-server.tsx` reads the first one
 * too, before anything is drawn.
 */
const SCHEME = "scheme";
const TONE = "tone";

export const SCHEMES = ["system", "light", "dark"] as const;
type Scheme = (typeof SCHEMES)[number];

export function schemeOf(value: string | null): Scheme {
  return SCHEMES.find((scheme) => scheme === value) ?? "system";
}

const [scheme, setScheme] = createSignal(
  schemeOf(localStorage.getItem(SCHEME)),
);
const [hasTone, setHasTone] = createSignal(
  localStorage.getItem(TONE) !== "off",
);
export { hasTone, scheme };

export function chooseScheme(next: Scheme) {
  setScheme(next);
  if (next === "system") {
    localStorage.removeItem(SCHEME);
    delete document.documentElement.dataset["scheme"];
  } else {
    localStorage.setItem(SCHEME, next);
    document.documentElement.dataset["scheme"] = next;
  }
}

export function chooseTone(isOn: boolean) {
  setHasTone(isOn);
  if (isOn) {
    localStorage.removeItem(TONE);
  } else {
    localStorage.setItem(TONE, "off");
  }
}
