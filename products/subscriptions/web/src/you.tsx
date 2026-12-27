import { A } from "@solidjs/router";
import type { User } from "@supabase/supabase-js";
import { createResource, createSignal, Show } from "solid-js";

import { Icon, IconButton } from "./icon";
import { Alert } from "./live";
import { SETTINGS_PATH } from "./sections";
import { describe, supabase } from "./supabase";

/** What the sign-in knew, which is not the same from every provider. */
function textIn({ user_metadata: known }: User, names: Array<string>) {
  return names.flatMap((name) => {
    const value: unknown = known[name];
    return typeof value === "string" ? [value] : [];
  })[0];
}

/** Who is signed in, first among the profiles. */
export function You() {
  const [error, setError] = createSignal<string>();
  const [user] = createResource(async () => {
    const { data } = await supabase.auth.getSession();
    return data.session?.user;
  });

  async function signOut() {
    const { error: failure } = await supabase.auth.signOut({ scope: "local" });
    if (failure) {
      setError(describe("Sign-out", failure));
    }
  }

  return (
    <section data-you>
      <Show when={user()}>
        {(known) => (
          <>
            <Show when={textIn(known(), ["avatar_url", "picture"])}>
              {(address) => (
                <img
                  src={address()}
                  alt=""
                  width="1"
                  height="1"
                  referrerpolicy="no-referrer"
                />
              )}
            </Show>
            <div>
              <h2>
                {textIn(known(), ["full_name", "name", "user_name"]) ?? "You"}
              </h2>
              <p>{known().email}</p>
            </div>
          </>
        )}
      </Show>
      <A href={SETTINGS_PATH} data-button>
        <Icon name="settings" /> Settings
      </A>
      <IconButton
        name="log-out"
        label="Sign out"
        onClick={() => void signOut()}
      />
      <Show when={error()}>{(message) => <Alert>{message()}</Alert>}</Show>
    </section>
  );
}
