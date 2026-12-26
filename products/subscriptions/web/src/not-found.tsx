import { useLocation } from "@solidjs/router";

import { Title } from "./title";

export function NotFound() {
  const location = useLocation();
  return (
    <>
      <Title>Not found</Title>
      <p>Nothing is at {location.pathname}</p>
    </>
  );
}
