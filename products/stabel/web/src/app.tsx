import { Router } from "@solidjs/router";
import type { RouteSectionProps } from "@solidjs/router";
import { Suspense } from "solid-js";
import { MetaProvider } from "@solidjs/meta";
import { FileRoutes } from "@solidjs/start/router";
import stabelIcon from "@ojb/tokens/stabel-icon.svg?url";

import { identity } from "./identity";

import "./app.css";

function Site(props: RouteSectionProps) {
  const current = (path: string) =>
    props.location.pathname === path ? "page" : undefined;

  return (
    <MetaProvider>
      <header>
        <a href="#main">Skip to content</a>
        <nav aria-label="Main navigation">
          <a
            href="/"
            aria-current={current("/")}
            aria-label={`${identity.appName} home`}
          >
            <img src={stabelIcon} alt="" width="24" height="24" />
            {identity.appName}
          </a>
          <a href="/#highlights">Highlights</a>
          <a href="/privacy" aria-current={current("/privacy")}>
            Privacy
          </a>
          <a href="/support" aria-current={current("/support")}>
            Support
          </a>
        </nav>
      </header>
      <Suspense>{props.children}</Suspense>
      <footer>
        <nav aria-label="Legal and support">
          <a href="/privacy" aria-current={current("/privacy")}>
            Privacy
          </a>
          <a href="/support" aria-current={current("/support")}>
            Support
          </a>
          <a href="/library" aria-current={current("/library")}>
            Exercise library
          </a>
        </nav>
      </footer>
    </MetaProvider>
  );
}

// Links are the browser's own, so it moves focus and announces the new page.
export default function App() {
  return (
    <Router root={Site} explicitLinks>
      <FileRoutes />
    </Router>
  );
}
