import { Title } from "@solidjs/meta";
import { getRequestEvent, isServer } from "solid-js/web";

import { identity } from "../identity";

export default function NotFound() {
  if (isServer) {
    const event = getRequestEvent();
    if (!event) {
      throw new Error("Missing server request event for not-found route");
    }
    event.response.status = 404;
    event.response.statusText = "Not Found";
  }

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
