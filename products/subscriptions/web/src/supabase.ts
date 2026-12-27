import { createClient } from "@supabase/supabase-js";

import type { Database } from "./database.types";

declare global {
  interface ImportMetaEnv {
    readonly VITE_SUPABASE_URL: string;
    readonly VITE_SUPABASE_ANON_KEY: string;
  }
}

export const supabase = createClient<Database>(
  import.meta.env.VITE_SUPABASE_URL,
  import.meta.env.VITE_SUPABASE_ANON_KEY,
  { auth: { flowType: "pkce" } },
);

export function describe(
  operation: string,
  error: { code?: string | undefined; message: string },
) {
  const code = error.code === undefined ? "" : ` (${error.code})`;
  return `${operation} failed: ${error.message}${code}`;
}
