// The rule table. This file changes when the taste changes, and for no other
// reason — the engine in ./check.mjs and the entry points above it stay put.
//
// Every rule cites the reference file it enforces, so a failure points at a
// decision the owner stated rather than asserting a preference of its own.

/**
 * @typedef {object} Rule
 * @property {string} id         Stable name, printed on failure.
 * @property {RegExp} files      Which files the rule applies to.
 * @property {RegExp} pattern    A match is a violation. Must carry /g.
 * @property {RegExp} [allowLine] Lines matching this are exempt.
 * @property {string} reason     What the rule is, and where it is written down.
 */

/** A line that is only a comment: prose about the code, not text in the UI. */
const COMMENT = /^\s*(?:\/\/|\/?\*|\{\/\*)/u;

/** @type {readonly Rule[]} */
export const RULES = [
  {
    id: "raw-radius",
    files: /\.(css|tsx?)$/u,
    // The whitespace sits inside the lookahead on purpose. Written as
    // `:\s*(?!…)` the `\s*` backtracks to zero width, the lookahead inspects
    // the space rather than the value, and the rule flags its own compliant
    // form. Same shape in no-shadow, no-animation and no-transition-duration.
    // The value must be the whole declaration, not merely start it: `0\b` alone
    // also accepts `0.5em`, because the boundary sits between the 0 and the dot.
    pattern: /border-radius:(?!\s*(?:0|var\(--radius[\w-]*\))\s*(?:;|\}|$))/gmu,
    reason: "radius comes from the voice — voices.md",
  },
  {
    id: "no-shadow",
    files: /\.(css|tsx?)$/u,
    pattern: /box-shadow:(?!\s*none\b)/gu,
    reason: "shadows do not exist; floating layers use a hairline border",
  },
  {
    id: "no-text-shadow",
    files: /\.(css|tsx?)$/u,
    pattern: /text-shadow:(?!\s*none\b)|\bdrop-shadow\(/gu,
    reason: "shadows do not exist, on text or shapes — form-space-motion.md",
  },
  {
    id: "no-edge-stripe",
    files: /\.(css|tsx?)$/u,
    // `border-left-width` and the like are caught too: the closed list has no
    // border that sits on one side of the inline axis.
    pattern:
      /border-(?:inline-start|inline-end|left|right)(?:-(?:width|style|color))?:(?!\s*(?:0|none)\s*(?:;|\}|$))/gmu,
    reason: "no edge stripe; the border list is closed — form-space-motion.md",
  },
  {
    id: "no-gradient",
    // Tokens write the one blur there is.
    files:
      /^(?!.*packages\/tokens\/src\/(?:data\/tone\.css|emit\/)).*\.(css|tsx?)$/u,
    pattern: /\b(?:linear|radial|conic)-gradient\(|(?<![\w.-])blur\(/gu,
    reason:
      "surfaces are flat, and the one blur is tone.css from tokens — form-space-motion.md",
  },
  {
    id: "no-caps",
    files: /\.(css|tsx?)$/u,
    pattern:
      /text-transform:\s*(?:uppercase|capitalize)\b|font-variant(?:-caps)?:[^;}]*\b(?:small|petite|unicase|titling)|letter-spacing:(?!\s*(?:0|normal)\s*(?:;|\}|$))/gmu,
    reason: "no capitals, small caps or tracking — typography.md",
  },
  {
    id: "no-emoji",
    files: /\.(css|tsx?)$/u,
    // Extended_Pictographic alone also holds ©, ™ and ↗, which are text until a
    // variation selector says otherwise.
    pattern: /\p{Emoji_Presentation}|\p{Extended_Pictographic}\uFE0F/gu,
    reason: "no emoji — language.md",
  },
  {
    id: "no-middle-dot",
    files: /\.tsx$/u,
    pattern: /[·•]|&(?:middot|bull);/gu,
    allowLine: COMMENT,
    reason: "each fact is its own element, not joined by dots — language.md",
  },
  {
    id: "no-em-dash-in-ui",
    files: /\.tsx$/u,
    pattern: /—|&mdash;/gu,
    allowLine: COMMENT,
    reason:
      "UI text takes a full stop or a comma, not an em dash — language.md",
  },
  {
    id: "no-hex-colour",
    files: /\.(css|tsx?)$/u,
    pattern: /(?<![\w&])#[0-9a-fA-F]{3,8}\b/gu,
    reason: "colour is OKLCH derived from seeds — colour.md",
  },
  {
    id: "no-legacy-colour-fn",
    files: /\.(css|tsx?)$/u,
    pattern: /\b(rgba?|hsla?)\(/gu,
    reason: "colour is OKLCH derived from seeds — colour.md",
  },
  {
    id: "no-px-spacing",
    files: /\.(css|tsx?)$/u,
    // px is permitted only on borders and outlines (the hairline).
    pattern: /(?<!\w)-?\d*\.?\d+px\b/gu,
    allowLine: /border|outline|--hairline|stroke-width/u,
    reason: "spacing is em, ch or lh — form-space-motion.md",
  },
  {
    id: "raw-duration",
    files: /\.(css|tsx?)$/u,
    // Motion is a voice decision now, so the rule can no longer be "nothing
    // moves" — it is "no component decides how long". A quiet product cannot
    // move whatever its CSS says, because its `--motion` resolves to 0s; that
    // is a stronger guarantee than this rule ever was, and it is why @keyframes
    // is no longer flagged outright. `0s` written literally stays legal, since
    // it is the one duration that cannot be wrong.
    pattern:
      /\b(?:transition|animation)[\w-]*:[^;}]*?\b(?!0s\b)\d+(?:\.\d+)?m?s\b/gu,
    reason: "duration comes from the voice: var(--motion) — voices.md",
  },
  {
    id: "voice-values-are-generated",
    // Everywhere except the tokens package, which is where these values come
    // from by definition — the generated voice stylesheets and the emitter that
    // writes them. Anyone else declaring one is choosing a value outside the
    // closed set, which is the whole thing a voice prevents.
    files: /^(?!packages\/tokens\/).*\.(css|tsx?)$/u,
    // Not anchored to the line start: these are usually written inline, as
    // `:root { --radius: 0 }`, and an anchored pattern silently missed every
    // one of them.
    pattern:
      /--(?:radius|motion|brand|on-brand|area|near|font-display|weight-display)[\w-]*\s*:/gu,
    reason: "a product picks a voice, not values — voices.md",
  },
  {
    id: "no-accent-tokens",
    files: /\.(css|tsx?)$/u,
    pattern: /--(?:primary|accent|success|warning|info)\b/gu,
    reason:
      "no accent or state colours; --brand and --danger are the only two shared — colour.md",
  },
  {
    id: "no-danger-fill",
    files: /\.(css|tsx?)$/u,
    pattern: /(background|background-color|fill):\s*var\(--danger\)/gu,
    reason: "red is text and icons only, never a fill — colour.md",
  },
  {
    id: "no-default-export",
    // SolidStart loads app.tsx, entry-*.tsx and every route file through
    // `.default`, and tools load their *.config.ts the same way. api.md governs
    // a package's public import surface; these files are never imported by
    // name, so they are exempt.
    files:
      /^(?!(?:.*\/)?products\/[^/]+\/web\/src\/(?:app\.tsx|entry-[^/]+\.tsx|routes\/)|(?:.*\/)?[^/]+\.config\.ts$).*\.tsx?$/u,
    pattern: /^export default\b/gmu,
    reason: "named exports only — api.md",
  },
  {
    id: "no-inline-style",
    files: /\.tsx?$/u,
    pattern: /\bstyle\s*=\s*[{"']/gu,
    reason: "no style attribute, no exceptions — css-authoring.md",
  },
  {
    id: "no-class-attribute",
    files: /\.tsx?$/u,
    // Solid renders `class`; `className` and `classList` are rejected too, so
    // the rule does not depend on which spelling a library expects.
    pattern: /\b(class|className)\s*=\s*[{"']|\bclassList\s*=/gu,
    reason: "style by element and ARIA or data attribute — css-authoring.md",
  },
  {
    id: "no-class-selector",
    files: /\.css$/u,
    // A selector opening with a class, at the start of a line. Attribute
    // selectors containing a dot (e.g. [href=".pdf"]) do not match.
    pattern: /^\s*\.[a-zA-Z][\w-]*(?=[\s,:.[{>+~])/gmu,
    reason:
      "no classes; element and attribute selectors only — css-authoring.md",
  },
];

/** Files the rules can speak about at all. */
export const CHECKABLE = /\.(css|tsx?)$/u;

/** A line containing this is a documented, deliberate breach. */
export const ESCAPE_HATCH = "taste-allow";
