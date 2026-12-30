import { For, Show } from "solid-js";

import icons from "../../public/icons.svg?raw";
import privacy from "../../../store/privacy.md?raw";
import { Head } from "../head";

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

const HEADING = /^(##|###) (.+) \{([a-z0-9-]+)\}$/u;
const ITEM = /^- \{([a-z0-9-]+)\} (?:\[(.+?)\]\((.+?)\)|(.+?))(?:: (.+))?$/u;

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

/** The app reads the same text. What stands before the first group is the short answer. */
function readText(text: string) {
  const answer: Array<Block> = [];
  const groups: Array<Group> = [];
  let blocks = answer;
  for (const line of text.split("\n")) {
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

/** Lucide's glyph. Its name is always beside it, so nothing is said. */
function Icon(props: { readonly name: string }) {
  if (!icons.includes(`<symbol id="${props.name}"`)) {
    throw new Error(`public/icons.svg has no ${props.name}`);
  }
  return (
    <svg aria-hidden="true">
      <use href={`/icons.svg#${props.name}`} />
    </svg>
  );
}

function ItemLine(props: { readonly item: Item }) {
  // The app opens these itself. Here the words beside them say the way.
  const link = () =>
    props.item.link?.startsWith("stabel:") ? undefined : props.item.link;
  return (
    <li>
      <Icon name={props.item.icon} />
      <div>
        <Show
          when={link()}
          fallback={
            <Show when={props.item.about} fallback={props.item.name}>
              <strong>{props.item.name}</strong>
            </Show>
          }
        >
          {(href) => <a href={href()}>{props.item.name}</a>}
        </Show>
        <Show when={props.item.about}>
          <p>{props.item.about}</p>
        </Show>
      </div>
    </li>
  );
}

function Blocks(props: { readonly blocks: ReadonlyArray<Block> }) {
  return (
    <For each={props.blocks}>
      {(block) => {
        switch (block.kind) {
          case "items":
            return (
              <ul data-icons>
                <For each={block.items}>
                  {(item) => <ItemLine item={item} />}
                </For>
              </ul>
            );
          case "list":
            return (
              <ul>
                <For each={block.lines}>{(line) => <li>{line}</li>}</For>
              </ul>
            );
          case "paragraph":
            return <p>{block.text}</p>;
        }
      }}
    </For>
  );
}

/** A group, closed. The short of it is in its parts, and the last part is the full text, closed too. */
function Details(props: { readonly group: Group }) {
  const short = () => props.group.parts.slice(0, -1);
  return (
    <details>
      <summary>
        <Icon name={props.group.icon} />
        <div>
          <h3>{props.group.name}</h3>
          <Blocks blocks={props.group.blocks} />
        </div>
        <Icon name="chevron-right" />
      </summary>
      <For each={short()}>
        {(part) => (
          <section>
            <h4>{part.name}</h4>
            <Blocks blocks={part.blocks} />
          </section>
        )}
      </For>
      <For each={props.group.parts.slice(-1)}>
        {(full) => (
          <details>
            <summary>
              <Icon name={full.icon} />
              <h4>{full.name}</h4>
              <Icon name="chevron-right" />
            </summary>
            <Blocks blocks={full.blocks} />
          </details>
        )}
      </For>
    </details>
  );
}

export default function Privacy() {
  const { answer, groups } = readText(privacy);

  return (
    <main id="main" data-privacy>
      <Head
        title="Privacy"
        description="What Stabel keeps, where it is kept, and what it reads from Health."
      />
      <article>
        <h1>Privacy</h1>
        <Blocks blocks={answer} />
        <h2>Details</h2>
        <For each={groups.filter(({ parts }) => parts.length > 0)}>
          {(group) => <Details group={group} />}
        </For>
        <For each={groups.filter(({ parts }) => parts.length === 0)}>
          {(group) => (
            <section>
              <h2>{group.name}</h2>
              <Blocks blocks={group.blocks} />
            </section>
          )}
        </For>
      </article>
    </main>
  );
}
