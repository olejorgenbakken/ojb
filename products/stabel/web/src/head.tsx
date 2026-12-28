import { Meta, Title } from "@solidjs/meta";

import { identity } from "./identity";

export function Head(props: { title: string; description: string }) {
  const title = () => `${identity.appName} | ${props.title}`;

  return (
    <>
      <Title>{title()}</Title>
      <Meta name="description" content={props.description} />
      <Meta property="og:title" content={title()} />
      <Meta property="og:description" content={props.description} />
    </>
  );
}
