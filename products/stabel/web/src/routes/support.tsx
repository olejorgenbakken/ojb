import { Show } from "solid-js";

import { Head } from "../head";
import { identity } from "../identity";

export default function Support() {
  return (
    <main id="main">
      <Head
        title="Support"
        description="How to get help with Stabel, and how plans and rep counting work."
      />
      <article>
        <h1>Support</h1>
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
            session length. The app changes it when the figures ask for it, says
            why, and every change can be undone.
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
