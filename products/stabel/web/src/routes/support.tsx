import { Show } from "solid-js";
import { Title } from "@solidjs/meta";

import { identity } from "../identity";

export default function Support() {
  return (
    <main>
      <Title>{`${identity.appName} | Support`}</Title>
      <article>
        <h1>Support</h1>
        <p>{identity.appName} is in development.</p>
        <Show when={identity.supportEmail}>
          {(email) => (
            <p>
              Support: <a href={`mailto:${email()}`}>{email()}</a>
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
