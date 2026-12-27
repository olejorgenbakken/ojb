import { Show } from "solid-js";

import { Icon } from "./icon";
import type { Name } from "./icon";

/** On or off, and done at once. Without its label where the name is beside it. */
export function Toggle(props: {
  label: string;
  icon?: Name;
  note?: string | undefined;
  isBare?: boolean;
  isOn: boolean;
  isDisabled?: boolean;
  onChange: (isOn: boolean) => void;
}) {
  return (
    <label data-toggle>
      <Show when={props.isBare !== true}>
        <Show when={props.icon}>{(name) => <Icon name={name()} />}</Show>
        <span>
          {props.label}
          <Show when={props.note}>{(note) => <small>{note()}</small>}</Show>
        </span>
      </Show>
      <input
        type="checkbox"
        role="switch"
        aria-label={props.isBare === true ? props.label : undefined}
        title={props.isBare === true ? props.label : undefined}
        checked={props.isOn}
        aria-checked={props.isOn}
        disabled={props.isDisabled === true}
        onChange={(event) => {
          props.onChange(event.currentTarget.checked);
          // It shows what is true, also when that did not change.
          event.currentTarget.checked = props.isOn;
        }}
      />
    </label>
  );
}
