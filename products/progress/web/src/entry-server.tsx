import { createHandler, StartServer } from "@solidjs/start/server";
import stabelIcon from "@ojb/tokens/stabel-icon.svg?url";

import { identity } from "./identity";

export default createHandler(({ request }) => (
  <StartServer
    document={({ assets, children, scripts }) => (
      <html lang="en">
        <head>
          <meta charset="utf-8" />
          <meta
            name="viewport"
            content="width=device-width, initial-scale=1, viewport-fit=cover"
          />
          <meta
            name="description"
            content="Strength training plans and repetition counting on Apple Watch."
          />
          <title>{identity.appName} | Strength training</title>
          {identity.domain && (
            <link
              rel="canonical"
              href={`https://${identity.domain}${new URL(request.url).pathname}`}
            />
          )}
          <link rel="icon" href={stabelIcon} type="image/svg+xml" />
          {assets}
        </head>
        <body>
          {children}
          {scripts}
        </body>
      </html>
    )}
  />
));
