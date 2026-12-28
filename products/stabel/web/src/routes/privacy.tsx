import { For } from "solid-js";

import privacy from "../../../store/privacy.md?raw";
import { Head } from "../head";

function listItems(block: string): Array<string> | null {
  const items: Array<string> = [];
  for (const line of block.split("\n")) {
    if (line.startsWith("- ")) {
      items.push(line.slice(2));
    } else if (line.startsWith("  ") && items.length > 0) {
      items[items.length - 1] += ` ${line.trim()}`;
    } else {
      return null;
    }
  }
  return items.length > 0 ? items : null;
}

function renderBlock(block: string) {
  if (block.startsWith("# ")) {
    return <h1>{block.slice(2)}</h1>;
  }
  if (block.startsWith("## ")) {
    return <h2>{block.slice(3)}</h2>;
  }

  const items = listItems(block);
  if (items) {
    return (
      <ul>
        <For each={items}>{(item) => <li>{item}</li>}</For>
      </ul>
    );
  }

  return <p>{block.replaceAll(/\s*\n\s*/gu, " ")}</p>;
}

export default function Privacy() {
  const blocks = privacy
    .trim()
    .split(/\n\s*\n/gu)
    .map((block) => block.trim());

  return (
    <main id="main">
      <Head
        title="Privacy"
        description="What Stabel keeps, where it is kept, and what it reads from Health."
      />
      <article>{blocks.map((block) => renderBlock(block))}</article>
    </main>
  );
}
