# Websites

`products/stabel/web` (stabel.app), `products/home/web` (lmfaole.party) and `products/backrow/web`
(backrow.download). `ci` owns them, and how they are built and hosted. Its session is in `ci.md`.

## Decided

- **No tracking, cookies or analytics, and no script on any page.** `script-src 'none'` in `_headers` stays
  on all the sites for good (`ci`). It is what keeps the privacy text true: Cloudflare puts its script against bots
  (`challenge-platform`) in the pages, which cannot be turned off on the free plan, and this line stops it. So it is not
  loosened, not even for one script, before the privacy text has been changed. `Websites` is red when it is gone.
- **What a page says about an app** is checked by the owner of that app. Words come from `adviser-writing`,
  advice on training or health waits for its adviser, and a change to a privacy text for `adviser-legal`.
- **`store/privacy.md` is shown both in the app and at `/privacy`.** So a change is live on the website at
  once, and in the app with its next build.
- **HSTS at Cloudflare replaces ours on stabel.app.** Left as it is (`coordination` and `ci`): all of `.app`
  is HTTPS only in browsers anyway.
- **Address and phone number** are the secrets `VITE_ADDRESS` and `VITE_PHONE`, saved first when tips are
  sold (`adviser-security`). From then on the build must stop when one is missing (`adviser-legal`).
- **Backrow has one page, `backrow.download/privacy`,** with its name and the name of the repo owner (the repo owner,
  2026-12-30). The front page sends there until it has something of its own. Nothing else about Backrow is public before
  `coordination` says so. The support page will say that the app downloads no films or music.
- **No logging or analytics for the Worker `backrow`,** or its privacy text is no longer true (`adviser-legal`).
- **`backrow.download` is connected to the Worker `backrow` in Cloudflare by hand,** as a custom domain. The token for the
  deployment does not do it, and only reaches the Workers it names: a new site needs its Worker made and added there first. The records for e-mail in the zone are not part of it, and are left alone.

- **The glyphs on the privacy page** are in `products/stabel/web/public/icons.svg`, from Lucide. The build stops when
  `privacy.md` names one that is not there, or has a line or a part that cannot be read or filled in.
- **Backrow's page is made from its own `store/privacy.md`** by `products/backrow/web/vite.config.ts`, with the code and the
  style of Stabel's in `privacy.ts` and `privacy.css` there. Its glyphs are in `products/backrow/web/public/icons.svg`, from
  Lucide, each under Apple's name, as in the text. A new icon in the text is added there in the same change.

## After a change

`Websites` puts `main` on Cloudflare in about a minute, and its last step asks the sites if they answer
right. The session of `ci` cannot reach them, so read that step. What it does not see is a cookie or a
request in a real browser, and the pages under the front page. A session that can reach them looks at:

- 200 on `/`, `/privacy`, `/support`, `/library` and `/exercises.json`, and 404 on a page that is missing.
- `server: cloudflare` and `script-src 'none'`. No `set-cookie`, `nel` or `report-to`.
- `www` and `http://` go to the bare domain with path and query. `/features` goes to `/#highlights`.
- No cookie in a browser, and nothing fetched from another host. **Cloudflare shows its scripts only to a
  browser**, so `curl` with its own name does not see them.

`pnpm --filter @ojb/stabel-web test:e2e` follows every link and tries contrast, width and the keyboard. The
build does not stop at a link to a missing page: it makes the 404 page there instead.

## Open

- **#279, new words on the front page.** After the merge, look at stabel.app: seven cards and no gap.
- **#186:** when Vercel is no longer the way back, remove `vercel.json` and the redirect in
  `vite.config.ts`. Until then the way back is the page from 15:45 UTC on 2026-12-28.
- **Before the app is released,** the privacy text must say how long crash reports are kept (#155). "The
  developer reads them at Apple and keeps no copy" waits for the repo owner to confirm it.
- **#280:** a new picture for the equipment card, which needs a Mac.
- `PRODUCT.md` in `products/stabel/web` says what the site may claim. No App Store badge before the release.
