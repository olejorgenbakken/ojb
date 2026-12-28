import { A, Router } from "@solidjs/router";
import type { RouteSectionProps } from "@solidjs/router";
import { Suspense } from "solid-js";
import { MetaProvider } from "@solidjs/meta";
import { FileRoutes } from "@solidjs/start/router";
import stabelIcon from "@ojb/tokens/stabel-icon.svg?url";

import { identity } from "./identity";

import "./app.css";

function Site(props: RouteSectionProps) {
  return (
    <MetaProvider>
      <header>
        <nav aria-label="Main navigation">
          <A href="/" end aria-label={`${identity.appName} home`}>
            <img src={stabelIcon} alt="" width="24" height="24" />
            {identity.appName}
          </A>
          <A href="/#highlights">Highlights</A>
          <A href="/privacy">Privacy</A>
          <A href="/support">Support</A>
        </nav>
      </header>
      <Suspense>{props.children}</Suspense>
      <footer>
        <nav aria-label="Legal and support">
          <A href="/privacy">Privacy</A>
          <A href="/support">Support</A>
        </nav>
      </footer>
    </MetaProvider>
  );
}

export default function App() {
  return (
    <Router root={Site}>
      <FileRoutes />
    </Router>
  );
}
