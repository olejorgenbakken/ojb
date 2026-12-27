import { Router } from "@solidjs/router";
import type { RouteSectionProps } from "@solidjs/router";
import { FileRoutes } from "@solidjs/start/router";
import { isAuthImplicitGrantRedirectError } from "@supabase/supabase-js";
import type { Provider, Session } from "@supabase/supabase-js";
import {
  createSignal,
  Match,
  onCleanup,
  Show,
  Suspense,
  Switch,
} from "solid-js";

import { forget } from "./kept";
import { Alert } from "./live";
import { forgetTold, Notifier } from "./notify";
import {
  HomeLink,
  ListLinks,
  MediaLinks,
  PlaceLinks,
  SectionsError,
  SectionsProvider,
  useSections,
} from "./sections";
import { describe, supabase } from "./supabase";
import { Title } from "./title";
import { useGlide } from "./glide";

import "./app.css";

/** Beside the page where there is room, and under it where not: first where the
    app can be, then what is in the section that is open. */
function Sidebar() {
  // There is one connection, and the page beside reports when it is lost.
  const live = { ...useSections(), liveError: () => undefined };
  return (
    <nav>
      <div data-places>
        <SectionsError live={live} />
        <PlaceLinks />
        <MediaLinks live={live} />
      </div>
      <ListLinks live={live} />
    </nav>
  );
}

/** Every page, or the sign-in in its place. */
function Root(props: RouteSectionProps) {
  useGlide();
  const [session, setSession] = createSignal<Session | null>();
  const [authError, setAuthError] = createSignal<string>();

  const { data } = supabase.auth.onAuthStateChange((_event, next) => {
    if (!next) {
      void forget();
      forgetTold();
    }
    setSession(next);
  });
  onCleanup(() => {
    data.subscription.unsubscribe();
  });

  // Resolves once the redirect back from a provider has been handled, and is
  // the only place a refused sign-in is reported.
  async function reportRedirectError() {
    const { error } = await supabase.auth.initialize();
    if (!error) {
      return;
    }
    const code = isAuthImplicitGrantRedirectError(error)
      ? error.details?.code
      : error.code;
    setAuthError(describe("Sign-in", { code, message: error.message }));
  }
  void reportRedirectError();

  async function signIn(provider: Provider) {
    const { error } = await supabase.auth.signInWithOAuth({
      provider,
      options: { redirectTo: location.origin },
    });
    if (error) {
      setAuthError(describe("Sign-in", error));
    }
  }

  return (
    <Switch>
      <Match when={session() === null}>
        <main>
          <Title>Media</Title>
          <Show when={authError()}>{(error) => <Alert>{error()}</Alert>}</Show>
          <p>
            <button type="button" onClick={() => void signIn("github")}>
              Sign in with GitHub
            </button>{" "}
            <button type="button" onClick={() => void signIn("google")}>
              Sign in with Google
            </button>
          </p>
        </main>
      </Match>
      <Match when={session()?.user.id}>
        <SectionsProvider>
          <Sidebar />
          <Notifier />
          <main>
            <HomeLink />
            <Suspense>{props.children}</Suspense>
          </main>
        </SectionsProvider>
      </Match>
    </Switch>
  );
}

export default function App() {
  return (
    <Router root={Root}>
      <FileRoutes />
    </Router>
  );
}
