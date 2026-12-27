import { createSignal, Show } from "solid-js";

import { IconButton } from "./icon";
import { Alert } from "./live";
import { NotificationChoice } from "./notify";
import { describe, supabase } from "./supabase";

/** What concerns the one who is signed in, at the end of the profiles. */
export function Account() {
  const [error, setError] = createSignal<string>();

  async function signOut() {
    const { error: failure } = await supabase.auth.signOut({ scope: "local" });
    if (failure) {
      setError(describe("Sign-out", failure));
    }
  }

  return (
    <div data-account>
      <NotificationChoice />
      <Show when={error()}>{(message) => <Alert>{message()}</Alert>}</Show>
      <IconButton
        name="log-out"
        label="Sign out"
        onClick={() => void signOut()}
      />
    </div>
  );
}
