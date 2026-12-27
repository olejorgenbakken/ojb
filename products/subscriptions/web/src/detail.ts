import type { Column, Picture, Row } from "@ojb/tokens/data";

import type { List } from "./list";
import { createLive, failed } from "./live";
import type { RecordType } from "./sections";
import { supabase } from "./supabase";

/** One thing, and the lists that belong to it. */
export type Detail = {
  picture: Picture | null;
  columns: Array<Column>;
  row: Row;
  lists: Array<List>;
};

function isDetail(value: unknown): value is Detail {
  return typeof value === "object" && value !== null && "lists" in value;
}

export function createDetail(type: RecordType, id: string) {
  return createLive(`record/${type.name}/${id}`, type.tables, async () => {
    const { data, error } = await supabase.rpc("read_record", {
      type_name: type.name,
      id,
    });
    return error
      ? failed(`Read ${type.name}`, error)
      : { detail: isDetail(data) ? data : null };
  });
}
