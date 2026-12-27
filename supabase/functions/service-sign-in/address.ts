export const PROVIDERS = [
  "google",
  "spotify",
  "tmdb",
  "steam",
  "trakt",
] as const;
export type Provider = (typeof PROVIDERS)[number];

interface SignIn {
  provider: Provider;
  // Google, Spotify and Trakt: the client ID. TMDB: a request token.
  client: string;
  state: string;
  challenge: string;
  functions: string;
}

const address = (base: string, parameters: { [name: string]: string }) =>
  `${base}?${new URLSearchParams(parameters)}`;

/** Where to send him to sign in with a service. */
export function signInAddress(signIn: SignIn): string {
  const { client, state, challenge, functions } = signIn;
  const callback = `${functions}/service-callback`;
  const oauth = {
    client_id: client,
    response_type: "code",
    redirect_uri: callback,
    state,
    code_challenge: challenge,
    code_challenge_method: "S256",
  };

  switch (signIn.provider) {
    case "google":
      return address("https://accounts.google.com/o/oauth2/v2/auth", {
        ...oauth,
        scope: GOOGLE_SERVICES.map(({ scope }) => scope).join(" "),
        access_type: "offline",
        prompt: "consent",
      });
    case "spotify":
      // The address registered at Spotify belongs to an older function.
      return address("https://accounts.spotify.com/authorize", {
        ...oauth,
        redirect_uri: `${functions}/spotify-oauth-callback`,
        scope: "user-read-recently-played",
      });
    case "trakt":
      return address("https://auth.trakt.tv/oauth/authorize", oauth);
    case "tmdb":
      // These two add their own parameters, so the state is in the path.
      return address(`https://www.themoviedb.org/authenticate/${client}`, {
        redirect_to: `${callback}/${state}`,
      });
    case "steam":
      return address("https://steamcommunity.com/openid/login", {
        "openid.ns": "http://specs.openid.net/auth/2.0",
        "openid.mode": "checkid_setup",
        "openid.return_to": `${callback}/${state}`,
        "openid.realm": new URL(functions).origin,
        "openid.identity": "http://specs.openid.net/auth/2.0/identifier_select",
        "openid.claimed_id":
          "http://specs.openid.net/auth/2.0/identifier_select",
      });
  }
}

/** One sign-in with Google serves three services. */
export const GOOGLE_SERVICES = [
  {
    key: "gmail",
    scope: "https://www.googleapis.com/auth/gmail.readonly",
  },
  {
    key: "google_calendar",
    scope: "https://www.googleapis.com/auth/calendar.readonly",
  },
  {
    key: "youtube_data_api",
    scope: "https://www.googleapis.com/auth/youtube.readonly",
  },
];
