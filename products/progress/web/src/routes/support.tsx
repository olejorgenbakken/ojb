import { Show } from "solid-js";

import { identity } from "../identity";

export default function Support() {
  return (
    <main>
      <article>
        <h1>Support</h1>
        <p>
          {identity.appName} is in development. Support contact details will be
          published before release.
        </p>
        <Show when={identity.supportEmail}>
          {(email) => (
            <p>
              <a href={`mailto:${email()}`}>{email()}</a>
            </p>
          )}
        </Show>

        <section aria-labelledby="plans-title">
          <h2 id="plans-title">Training plans</h2>
          <p>
            A plan is built around the selected goal, available equipment and
            session length. Changes are shown before they are accepted and can
            be undone.
          </p>
        </section>

        <section aria-labelledby="watch-title">
          <h2 id="watch-title">Apple Watch</h2>
          <p>
            Repetition counting uses wrist movement. Exercises where the hands
            stay still may keep the planned count instead.
          </p>
        </section>
      </article>
    </main>
  );
}
