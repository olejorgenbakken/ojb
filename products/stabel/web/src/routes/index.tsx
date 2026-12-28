import { Title } from "@solidjs/meta";
import { For, Show } from "solid-js";

import features from "../../../features.json";
import { identity } from "../identity";

type Feature = (typeof features)[number];

const pictures = import.meta.glob<string>("../screenshots/*.avif", {
  eager: true,
  import: "default",
  query: "?url",
});

const picture = (name: string) => pictures[`../screenshots/${name}.avif`];

const sizes: Record<string, { width: number; height: number }> = {
  iphone: { width: 900, height: 1840 },
  watch: { width: 560, height: 880 },
};

// A feature that is new in the app is shown once its picture has been taken.
const at = (place: string) =>
  features.filter(
    (feature) => feature.place === place && picture(feature.name),
  );

function Device(props: { feature: Feature; first?: boolean }) {
  return (
    <picture>
      <Show when={picture(`${props.feature.name}-dark`)}>
        {(dark) => (
          <source media="(prefers-color-scheme: dark)" srcset={dark()} />
        )}
      </Show>
      <img
        src={picture(props.feature.name)}
        alt={props.feature.alt}
        {...sizes[props.feature.device]}
        fetchpriority={props.first ? "high" : undefined}
        loading={props.first ? undefined : "lazy"}
      />
    </picture>
  );
}

function Note(props: { feature: Feature }) {
  return (
    <Show when={props.feature.note}>
      <p data-note>{props.feature.note}</p>
    </Show>
  );
}

export default function Home() {
  return (
    <main id="main" data-home>
      <Title>{`${identity.appName} | Strength training`}</Title>
      <For each={at("hero")}>
        {(feature) => (
          <section data-hero aria-labelledby={`${feature.name}-title`}>
            <article>
              <div>
                <h1 id={`${feature.name}-title`}>{feature.title}</h1>
                <p>{feature.text}</p>
                <Note feature={feature} />
                <a href="#watch">See how a set is counted</a>
              </div>
              <Device feature={feature} first />
            </article>
          </section>
        )}
      </For>
      <For each={at("story")}>
        {(feature) => (
          <section
            data-story
            id={feature.name}
            aria-labelledby={`${feature.name}-title`}
          >
            <article>
              <div>
                <h2 id={`${feature.name}-title`}>{feature.title}</h2>
                <p>{feature.text}</p>
                <Note feature={feature} />
              </div>
              <Device feature={feature} />
            </article>
          </section>
        )}
      </For>
      <section
        data-highlights
        id="highlights"
        aria-labelledby="highlights-title"
      >
        <h2 id="highlights-title">Highlights</h2>
        <div data-bento>
          <For each={at("highlight")}>
            {(feature) => (
              <article>
                <div>
                  <h3>{feature.title}</h3>
                  <p>{feature.text}</p>
                </div>
                <Device feature={feature} />
              </article>
            )}
          </For>
        </div>
      </section>
      <section data-close aria-labelledby="close-title">
        <article>
          <h2 id="close-title">Free. No account. No ads. No tracking.</h2>
          <p>Apple Health is optional.</p>
          <p>Screens use example data. Stabel is not yet in the App Store.</p>
          <p data-note>
            iPhone, Apple Watch and Digital Crown are trademarks of Apple Inc.,
            registered in the U.S. and other countries and regions.
          </p>
        </article>
      </section>
    </main>
  );
}
