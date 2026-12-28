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
        <address>
          {identity.name}
          <Show when={identity.address}>
            <br />
            {identity.address}
          </Show>
          <Show when={identity.phone}>
            <br />
            <a href={`tel:${identity.phone?.replaceAll(" ", "")}`}>
              {identity.phone}
            </a>
          </Show>
          <br />
          <a href={`mailto:${identity.supportEmail}`}>
            {identity.supportEmail}
          </a>
        </address>
        <p>
          Leave out information about health that is not needed for the answer.
        </p>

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
