import { createSignal, Show } from "solid-js";

import { describe, supabase } from "./supabase";

/** Under the links, or on the overview where the links are not shown. */
export function SignOut() {
  const [error, setError] = createSignal<string>();

  async function signOut() {
    const { error: failure } = await supabase.auth.signOut({ scope: "local" });
    if (failure) {
      setError(describe("Sign-out", failure));
    }
  }

  return (
    <div data-account>
      <Show when={error()}>{(message) => <p role="alert">{message()}</p>}</Show>
      <button type="button" onClick={() => void signOut()}>
        Sign out
      </button>
    </div>
  );
}
