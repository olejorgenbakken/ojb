import { createHandler, StartServer } from "@solidjs/start/server";

/** What `device.ts` has kept. */
const SCHEME = `const scheme = localStorage.getItem("scheme");
if (scheme) document.documentElement.dataset.scheme = scheme;`;

export default createHandler(() => (
  <StartServer
    document={({ assets, children, scripts }) => (
      <html lang="en">
        <head>
          <meta charset="utf-8" />
          <meta
            name="viewport"
            content="width=device-width, initial-scale=1, viewport-fit=cover"
          />
          <title>Media</title>
          <link rel="icon" href="/favicon.svg" type="image/svg+xml" />
          <link rel="apple-touch-icon" href="/apple-touch-icon.png" />
          <link rel="manifest" href="/manifest.webmanifest" />
          {/* Before anything is drawn, or a dark page would start as white. */}
          <script innerHTML={SCHEME} />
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
