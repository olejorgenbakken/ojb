import { createHandler, StartServer } from "@solidjs/start/server";
import stabelIcon from "@ojb/tokens/stabel-icon.svg?url";

import { identity } from "./identity";

const address = (path: string) => `https://${identity.domain}${path}`;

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
          <link rel="canonical" href={address(new URL(request.url).pathname)} />
          <meta
            property="og:url"
            content={address(new URL(request.url).pathname)}
          />
          <meta property="og:type" content="website" />
          <meta property="og:site_name" content={identity.appName} />
          <meta property="og:image" content={address("/shared-link.png")} />
          <meta property="og:image:width" content="1200" />
          <meta property="og:image:height" content="630" />
          <meta
            property="og:image:alt"
            content="Stabel. Muscle is built between sessions, too."
          />
          <meta name="twitter:card" content="summary_large_image" />
          <link rel="icon" href={stabelIcon} type="image/svg+xml" />
          <link rel="apple-touch-icon" href="/apple-touch-icon.png" />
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
