import type { User } from "@supabase/supabase-js";
import { createResource, createSignal, Show } from "solid-js";

import { Icon } from "./icon";
import { Alert } from "./live";
import { describe, supabase } from "./supabase";
import { Title } from "./title";

/** What the sign-in knew, which is not the same from every provider. */
function textIn({ user_metadata: known }: User, names: Array<string>) {
  return names.flatMap((name) => {
    const value: unknown = known[name];
    return typeof value === "string" ? [value] : [];
  })[0];
}

function createUser() {
  const [user] = createResource(async () => {
    const { data } = await supabase.auth.getSession();
    return data.session?.user;
  });
  return user;
}

/** Who is signed in, which is what the page is about. */
export function You() {
  const user = createUser();
  return (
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
          <Title page="Profile">
            {textIn(known(), ["full_name", "name", "user_name"]) ?? "You"}
          </Title>
        </>
      )}
    </Show>
  );
}

/** What he signed in with, and the way out. */
export function Account() {
  const user = createUser();
  const [error, setError] = createSignal<string>();

  async function signOut() {
    const { error: failure } = await supabase.auth.signOut({ scope: "local" });
    if (failure) {
      setError(describe("Sign-out", failure));
    }
  }

  return (
    <>
      <div data-choice>
        <span>{user()?.email}</span>
        <button type="button" onClick={() => void signOut()}>
          <Icon name="log-out" /> Sign out
        </button>
      </div>
      <Show when={error()}>{(message) => <Alert>{message()}</Alert>}</Show>
    </>
  );
}
