import { Title } from "@solidjs/meta";

import { identity } from "../identity";

export default function NotFound() {
  return (
    <main id="main">
      <Title>{`${identity.appName} | Page not found`}</Title>
      <article>
        <h1>404: Page not found</h1>
        <p>
          <a href="/">Return to {identity.appName}</a>
        </p>
      </article>
    </main>
  );
}
