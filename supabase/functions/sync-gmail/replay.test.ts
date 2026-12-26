import assert from "node:assert/strict";
import { test } from "node:test";

import { replayHistory } from "./replay.ts";
import type { Page } from "./replay.ts";

const added = (id: string, message: string) => ({
  id,
  messagesAdded: [{ message: { id: message } }],
});
const deleted = (id: string, message: string) => ({
  id,
  messagesDeleted: [{ message: { id: message } }],
});

function mailbox(pages: Array<Page>, { time = Infinity, failOn = "" } = {}) {
  const recorded: Array<string> = [];
  return {
    recorded,
    read: async (_start: string, pageToken = "0") => {
      const page = pages[Number(pageToken)];
      if (!page) {
        throw new Error("Gmail API 404");
      }
      return page;
    },
    record: async (id: string, _thread: string | undefined, how: string) => {
      if (id === failOn) {
        throw new Error("Gmail API 429");
      }
      recorded.push(`${id} ${how}`);
    },
    hasTime: () => recorded.length < time,
  };
}

const TWO_PAGES: Array<Page> = [
  {
    history: [added("11", "a"), added("12", "b")],
    historyId: "20",
    nextPageToken: "1",
  },
  { history: [added("13", "c")], historyId: "25" },
];

test("ends where the mailbox was when it started reading", async () => {
  const box = mailbox(TWO_PAGES);
  assert.deepEqual(await replayHistory("10", box), {
    cursor: "20",
    recorded: 3,
    isDone: true,
  });
});

test("keeps what it managed when time runs out", async () => {
  const box = mailbox(TWO_PAGES, { time: 1 });
  assert.deepEqual(await replayHistory("10", box), {
    cursor: "11",
    recorded: 1,
    isDone: false,
  });
});

test("keeps what it managed when Gmail refuses", async () => {
  const { error, ...rest } = await replayHistory(
    "10",
    mailbox(TWO_PAGES, { failOn: "c" }),
  );
  assert.deepEqual(rest, { cursor: "12", recorded: 2, isDone: false });
  assert.match(String(error), /429/);
});

test("does not read a message that is already deleted", async () => {
  const box = mailbox([
    { history: [added("11", "a"), deleted("12", "a")], historyId: "12" },
  ]);
  await replayHistory("10", box);
  assert.deepEqual(box.recorded, ["a deleted"]);
});
