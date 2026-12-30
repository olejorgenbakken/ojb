import icons from "../../public/icons.svg?raw";
import privacy from "../../../store/privacy.md?raw";
import { Head } from "../head";
import { privacyHtml } from "../privacy";

/** Lucide's glyph. Its name is always beside it, so nothing is said. */
function glyph(name: string) {
  if (!icons.includes(`<symbol id="${name}"`)) {
    throw new Error(`public/icons.svg has no ${name}`);
  }
  return `<svg aria-hidden="true"><use href="/icons.svg#${name}"/></svg>`;
}

export default function Privacy() {
  return (
    <main id="main" data-privacy>
      <Head
        title="Privacy"
        description="What Stabel keeps, where it is kept, and what it reads from Health."
      />
      {/* The text is our own, and is written as HTML when the site is built. */}
      <article innerHTML={`<h1>Privacy</h1>${privacyHtml(privacy, glyph)}`} />
    </main>
  );
}
