import { useParams } from "@solidjs/router";
import { Show } from "solid-js";

import { ServicePage } from "../../../../services";

export default function Page() {
  const params = useParams<{ service: string }>();
  return (
    <Show keyed when={params.service}>
      {(key) => <ServicePage name={key} />}
    </Show>
  );
}
