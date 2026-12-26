import { A, Router } from "@solidjs/router";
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

import { Icon } from "./icon";
import { forget } from "./kept";
import { forgetTold, Notifier } from "./notify";
import { SectionLinks, SectionsProvider, useSections } from "./sections";
import { SignOut } from "./sign-out";
import { describe, supabase } from "./supabase";
import { Title } from "./title";

import "./app.css";

/** Beside the page where there is room, and only the way back where there is not. */
function Sidebar() {
  // There is one connection, and the page beside reports when it is lost.
  const live = { ...useSections(), liveError: () => undefined };
  return (
    <nav>
      <A href="/" end>
        <Icon name="house" />
        Overview
      </A>
      <SectionLinks live={live} />
      <SignOut />
    </nav>
  );
}

/** Every page, or the sign-in in its place. */
function Root(props: RouteSectionProps) {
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
          <Title>Personal</Title>
          <Show when={authError()}>
            {(error) => <p role="alert">{error()}</p>}
          </Show>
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
