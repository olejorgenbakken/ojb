// The page for a `store/privacy.md`, here and on backrow.download. The app reads the same text.

interface Item {
  readonly icon: string;
  readonly name: string;
  readonly about: string | undefined;
  readonly link: string | undefined;
}

/** Lines of the same kind that follow each other: with an icon, plain ones in a list, or a paragraph. */
type Block =
  | { readonly kind: "items"; readonly items: Array<Item> }
  | { readonly kind: "list"; readonly lines: Array<string> }
  | { readonly kind: "paragraph"; readonly text: string };

interface Group {
  readonly icon: string;
  readonly name: string;
  readonly blocks: Array<Block>;
  readonly parts: Array<Group>;
}

/** Writes Lucide's glyph for a name in braces. */
type Icon = (name: string) => string;

const HEADING = /^(##|###) (.+) \{([a-z0-9.-]+)\}$/u;
const ITEM = /^- \{([a-z0-9.-]+)\} (?:\[(.+?)\]\((.+?)\)|(.+?))(?:: (.+))?$/u;

function addLine(line: string, blocks: Array<Block>) {
  const last = blocks.at(-1);
  const found = ITEM.exec(line);
  if (found) {
    const [, icon = "", linked, link, plain, about] = found;
    const item = { icon, name: linked ?? plain ?? "", about, link };
    if (last?.kind === "items") {
      last.items.push(item);
    } else {
      blocks.push({ kind: "items", items: [item] });
    }
    return;
  }
  // Written wrong, so the build stops and nobody has to read the braces.
  if (/[{}]|^#/u.test(line)) {
    throw new Error(`privacy.md has a line that cannot be read: ${line}`);
  }
  if (!line.startsWith("- ")) {
    blocks.push({ kind: "paragraph", text: line });
  } else if (last?.kind === "list") {
    last.lines.push(line.slice(2));
  } else {
    blocks.push({ kind: "list", lines: [line.slice(2)] });
  }
}

/** What stands before the first group is the short answer. */
function readText(text: string) {
  const answer: Array<Block> = [];
  const groups: Array<Group> = [];
  let blocks = answer;
  for (const line of text.split("\n")) {
    // Something that is to be filled in, such as "[address]".
    if (/\[[^\]]*\](?!\()/u.test(line)) {
      throw new Error(`privacy.md is not finished: ${line}`);
    }
    const heading = HEADING.exec(line);
    if (heading) {
      const [, level, name = "", icon = ""] = heading;
      const group: Group = { icon, name, blocks: [], parts: [] };
      const siblings = level === "##" ? groups : groups.at(-1)?.parts;
      // The app would stop on it too.
      if (!siblings) {
        throw new Error(
          `privacy.md has a part before the first group: ${line}`,
        );
      }
      siblings.push(group);
      ({ blocks } = group);
    } else if (line.trim() !== "" && !line.startsWith("# ")) {
      addLine(line, blocks);
    }
  }
  return { answer, groups };
}

const escaped = (text: string) =>
  text
    .replaceAll("&", "&amp;")
    .replaceAll("<", "&lt;")
    .replaceAll('"', "&quot;");

/** An e-mail address can be wider than a column, so it has a place to break. */
const shown = (text: string) =>
  escaped(text).replaceAll(/(?<=\w@)(?=\w)/gu, "<wbr />");

function itemLine({ icon, name, about, link }: Item, glyph: Icon) {
  const words = shown(name);
  // The app opens the other links itself. Here the words beside them say the way.
  const title =
    link && /^(?:https|mailto):/u.test(link)
      ? `<a href="${escaped(link)}">${words}</a>`
      : about
        ? `<strong>${words}</strong>`
        : words;
  const rest = about ? `<p>${shown(about)}</p>` : "";
  return `<li>${glyph(icon)}<div>${title}${rest}</div></li>`;
}

function writtenBlock(block: Block, glyph: Icon): string {
  switch (block.kind) {
    case "items":
      return `<ul data-icons>${block.items.map((item) => itemLine(item, glyph)).join("")}</ul>`;
    case "list":
      return `<ul>${block.lines.map((line) => `<li>${shown(line)}</li>`).join("")}</ul>`;
    case "paragraph":
      return `<p>${shown(block.text)}</p>`;
  }
}

const written = (blocks: ReadonlyArray<Block>, glyph: Icon) =>
  blocks.map((block) => writtenBlock(block, glyph)).join("");

/** A group, closed. A part with no icons in it is the full text, and is closed too, as in the apps. */
function details({ icon, name, blocks, parts }: Group, glyph: Icon) {
  const inside = parts.map((part) => {
    const words = written(part.blocks, glyph);
    const isShort = part.blocks.some(({ kind }) => kind === "items");
    return isShort
      ? `<section><h4>${shown(part.name)}</h4>${words}</section>`
      : `<details><summary>${glyph(part.icon)}<h4>${shown(part.name)}</h4>${glyph("chevron-right")}</summary>${words}</details>`;
  });
  return `<details><summary>${glyph(icon)}<div><h3>${shown(name)}</h3>${written(blocks, glyph)}</div>${glyph("chevron-right")}</summary>${inside.join("")}</details>`;
}

/** What comes under the title of the page. */
export function privacyHtml(text: string, glyph: Icon) {
  const { answer, groups } = readText(text);
  const closed = groups.filter(({ parts }) => parts.length > 0);
  const open = groups.filter(({ parts }) => parts.length === 0);
  return [
    written(answer, glyph),
    "<h2>Details</h2>",
    ...closed.map((group) => details(group, glyph)),
    ...open.map(
      ({ name, blocks }) =>
        `<section><h2>${shown(name)}</h2>${written(blocks, glyph)}</section>`,
    ),
  ].join("");
}
