import { useParams } from "@solidjs/router";
import { Show } from "solid-js";

import { MediumServices } from "../../../../services";

export default function MediumPage() {
  const params = useParams<{ medium: string }>();
  return (
    <Show keyed when={params.medium}>
      {(medium) => <MediumServices medium={medium} />}
    </Show>
  );
}
