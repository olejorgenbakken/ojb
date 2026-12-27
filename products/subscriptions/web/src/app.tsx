import { Router, useLocation } from "@solidjs/router";
import type { RouteSectionProps } from "@solidjs/router";
import { FileRoutes } from "@solidjs/start/router";
import { isAuthImplicitGrantRedirectError } from "@supabase/supabase-js";
import type { Provider, Session } from "@supabase/supabase-js";
import {
  createEffect,
  createSignal,
  Match,
  on,
  onCleanup,
  Show,
  Suspense,
  Switch,
} from "solid-js";

import { Icon } from "./icon";
import { forget } from "./kept";
import { Alert } from "./live";
import { forgetTold, Notifier } from "./notify";
import {
  Here,
  ListLinks,
  MediaLinks,
  PlaceLinks,
  SectionsError,
  SectionsProvider,
  useSections,
} from "./sections";
import { SettingsProvider } from "./settings";
import { describe, supabase } from "./supabase";
import { Title } from "./title";
import { useGlide } from "./glide";

import "./app.css";

/** Beside the page where there is room. Where not it is one line over the page,
    and the rest is behind a button. */
function Sidebar() {
  // There is one connection, and the page beside reports when it is lost.
  const live = { ...useSections(), liveError: () => undefined };
  const location = useLocation();
  const [menu, setMenu] = createSignal<HTMLElement>();
  createEffect(
    on(
      () => location.pathname,
      () => menu()?.hidePopover(),
      { defer: true },
    ),
  );
  // Where there is room it is part of the page, and not over it.
  const wide = matchMedia("(width >= 60em)");
  const close = () => menu()?.hidePopover();
  wide.addEventListener("change", close);
  onCleanup(() => {
    wide.removeEventListener("change", close);
  });
  return (
    <nav>
      <div data-bar>
        <button
          type="button"
          popovertarget="menu"
          aria-label="Menu"
          title="Menu"
        >
          <Icon name="menu" />
          <Icon name="x" />
        </button>
        <Here live={live} />
      </div>
      <SectionsError live={live} />
      <div id="menu" popover ref={setMenu}>
        <div data-places>
          <PlaceLinks />
          <MediaLinks live={live} />
        </div>
        <ListLinks live={live} />
      </div>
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
        <SettingsProvider>
          <SectionsProvider>
            <Sidebar />
            <Notifier />
            <main>
              <Suspense>{props.children}</Suspense>
            </main>
          </SectionsProvider>
        </SettingsProvider>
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
