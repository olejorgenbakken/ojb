type Reference = { message?: { id?: string; threadId?: string } };

/** One answer from Gmail's `history.list`. */
export type Page = {
  history?: Array<{
    id: string;
    messagesAdded?: Array<Reference>;
    messagesDeleted?: Array<Reference>;
  }>;
  historyId?: string;
  nextPageToken?: string;
};

export type Replay = {
  /** Everything up to here is recorded, so the next run starts here. */
  cursor: string;
  recorded: number;
  isDone: boolean;
  /** What stopped it. The cursor still counts. */
  error?: unknown;
};

/**
 * Records what has happened in the mailbox since `start`, one message at a
 * time, until there is nothing left or `hasTime` says no. The mailbox keeps
 * changing, so a run that only counted when finished could fall behind for good.
 */
export async function replayHistory(
  start: string,
  {
    read,
    record,
    hasTime,
  }: {
    read: (start: string, pageToken?: string) => Promise<Page>;
    record: (
      id: string,
      threadId: string | undefined,
      lifecycle: "active" | "deleted",
    ) => Promise<void>;
    hasTime: () => boolean;
  },
): Promise<Replay> {
  let cursor = start;
  let recorded = 0;
  let end: string | undefined;
  let pageToken: string | undefined;

  try {
    do {
      const page = await read(start, pageToken);
      // The first page's, because mail can arrive while the rest are read.
      end ??= page.historyId;
      const changes = page.history ?? [];
      const deleted = new Set(
        changes.flatMap(({ messagesDeleted = [] }) =>
          messagesDeleted.map(({ message }) => message?.id),
        ),
      );

      for (const change of changes) {
        if (!hasTime()) {
          return { cursor, recorded, isDone: false };
        }
        for (const { message } of change.messagesAdded ?? []) {
          // One that is already gone cannot be read.
          if (message?.id && !deleted.has(message.id)) {
            await record(message.id, message.threadId, "active");
            recorded += 1;
          }
        }
        for (const { message } of change.messagesDeleted ?? []) {
          if (message?.id) {
            await record(message.id, message.threadId, "deleted");
            recorded += 1;
          }
        }
        cursor = change.id;
      }
      pageToken = page.nextPageToken;
    } while (pageToken);
  } catch (error) {
    return { cursor, recorded, isDone: false, error };
  }
  return { cursor: end ?? cursor, recorded, isDone: true };
}
