import { createSignal, Show } from "solid-js";

import { SectionLinks, useSections } from "../sections";
import { describe, supabase } from "../supabase";
import { Title } from "../title";

export default function Home() {
  const [error, setError] = createSignal<string>();

  async function signOut() {
    const { error: failure } = await supabase.auth.signOut({ scope: "local" });
    if (failure) {
      setError(describe("Sign-out", failure));
    }
  }

  return (
    <>
      <Title>Personal</Title>
      <nav>
        <SectionLinks live={useSections()} />
      </nav>
      <Show when={error()}>{(message) => <p role="alert">{message()}</p>}</Show>
      <p>
        <button type="button" onClick={() => void signOut()}>
          Sign out
        </button>
      </p>
    </>
  );
}
