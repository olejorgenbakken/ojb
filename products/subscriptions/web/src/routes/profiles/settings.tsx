import { sectionIcon } from "@ojb/tokens/data";
import { createSignal, For, Show } from "solid-js";
import type { ParentProps } from "solid-js";

import {
  chooseScheme,
  chooseTone,
  hasTone,
  scheme,
  schemeOf,
  SCHEMES,
} from "../../device";
import { Icon } from "../../icon";
import { forget } from "../../kept";
import { Alert, createLive, failed } from "../../live";
import { NotificationChoice } from "../../notify";
import { useSettings } from "../../settings";
import { supabase } from "../../supabase";
import { Title } from "../../title";
import { Toggle } from "../../toggle";
import { Account } from "../../you";

/** What is said at once, by the start of an id in the log. */
const KINDS = [
  { kind: "event", label: "Events coming up" },
  { kind: "price", label: "Lower prices on the wishlist" },
  { kind: "import", label: "Services that fail" },
];

const LABELS = { system: "As the system", light: "Light", dark: "Dark" };

const without = (values: ReadonlyArray<string>, value: string) =>
  values.filter((other) => other !== value);

function Group(props: ParentProps<{ title: string; note?: string }>) {
  return (
    <section data-settings>
      <h2>{props.title}</h2>
      <Show when={props.note}>{(note) => <p>{note()}</p>}</Show>
      {props.children}
    </section>
  );
}

function Media() {
  const settings = useSettings();
  const choices = createLive("section_choices", ["section_lists"], async () => {
    const { data, error } = await supabase
      .from("section_choices")
      .select("slug, title")
      .order("position")
      .overrideTypes<
        Array<{ slug: string; title: string }>,
        { merge: false }
      >();
    return error ? failed("Read section_choices", error) : { choices: data };
  });
  return (
    <Group title="Media" note="Shown in the menu and in Latest">
      <Show when={choices.error()}>{(error) => <Alert>{error()}</Alert>}</Show>
      <For each={choices.value()?.choices}>
        {({ slug, title }) => (
          <Toggle
            icon={sectionIcon(slug)}
            label={title}
            isOn={!settings.value().hidden_sections.includes(slug)}
            onChange={(isOn) => {
              const others = without(settings.value().hidden_sections, slug);
              settings.save({
                hidden_sections: isOn ? others : [...others, slug],
              });
            }}
          />
        )}
      </For>
    </Group>
  );
}

function Notifications() {
  const settings = useSettings();
  return (
    <Group title="Notifications">
      <NotificationChoice />
      <For each={KINDS}>
        {({ kind, label }) => (
          <Toggle
            label={label}
            isOn={!settings.value().muted.includes(kind)}
            onChange={(isOn) => {
              const others = without(settings.value().muted, kind);
              settings.save({ muted: isOn ? others : [...others, kind] });
            }}
          />
        )}
      </For>
      <label data-choice>
        Summary of everything else
        <select
          value={String(settings.value().summary_hour ?? "none")}
          onChange={(event) => {
            const { value } = event.currentTarget;
            settings.save({
              summary_hour: value === "none" ? null : Number(value),
            });
          }}
        >
          <option value="none">Never</option>
          <For each={Array.from({ length: 24 }, (_, hour) => hour)}>
            {(hour) => (
              <option value={String(hour)}>
                {String(hour).padStart(2, "0")}:00
              </option>
            )}
          </For>
        </select>
      </label>
    </Group>
  );
}

function Device() {
  const [cleared, setCleared] = createSignal(false);
  return (
    <Group title="This browser">
      <label data-choice>
        Appearance
        <select
          value={scheme()}
          onChange={(event) => {
            chooseScheme(schemeOf(event.currentTarget.value));
          }}
        >
          <For each={SCHEMES}>
            {(name) => <option value={name}>{LABELS[name]}</option>}
          </For>
        </select>
      </label>
      <Toggle
        label="Colour from the picture"
        note="Behind the page about one thing"
        isOn={hasTone()}
        onChange={chooseTone}
      />
      <p>
        <button
          type="button"
          onClick={() =>
            void (async () => {
              await forget();
              setCleared(true);
            })()
          }
        >
          Delete stored answers
        </button>{" "}
        <output>
          <Show when={cleared()}>
            <Icon name="circle-check" /> Deleted. Pages are read again when they
            open
          </Show>
        </output>
      </p>
    </Group>
  );
}

export default function SettingsPage() {
  const settings = useSettings();
  return (
    <>
      <Title>Settings</Title>
      <Show when={settings.error()}>{(error) => <Alert>{error()}</Alert>}</Show>
      <Group title="Account">
        <Account />
      </Group>
      <Media />
      <Group title="Details">
        <Toggle
          label="Show extra details on pages"
          note="Concerts by an artist, songs on an album, episodes of a podcast and more"
          isOn={settings.value().shows_details}
          onChange={(isOn) => {
            settings.save({ shows_details: isOn });
          }}
        />
        <Toggle
          label="Fetch what is missing"
          note="Every hour, from Deezer, Apple, TVmaze and TMDB"
          isOn={settings.value().fetches_details}
          onChange={(isOn) => {
            settings.save({ fetches_details: isOn });
          }}
        />
      </Group>
      <Notifications />
      <Device />
    </>
  );
}
