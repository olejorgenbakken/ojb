import assert from "node:assert/strict";
import { test } from "node:test";

import { answersWith } from "../_shared/answers.ts";
import { connect, stateOf } from "./connect.ts";
import type { Answer } from "./connect.ts";

const gives = (body: object) => answersWith(() => body);

const answer = (parameters: string): Answer => ({
  parameters: new URLSearchParams(parameters),
  verifier: "verifier",
  callback: "https://example.test/service-callback",
  secrets: { tmdb_api_key: "key", trakt_client_id: "client" },
  google: { id: "id", secret: "secret" },
});

test("the state is a parameter, or the end of the path", () => {
  const callback = "https://example.test/service-callback";
  assert.equal(stateOf(new URL(`${callback}?state=abc`)), "abc");
  assert.equal(stateOf(new URL(`${callback}/abc?approved=true`)), "abc");
});

test("Google connects only what was allowed", async () => {
  const connections = await connect(
    "google",
    answer("code=1"),
    gives({
      refresh_token: "lasting",
      scope: "https://www.googleapis.com/auth/youtube.readonly",
    }),
  );
  assert.deepEqual(connections, [
    { service_key: "youtube_data_api", secret: "lasting", details: {} },
  ]);
});

test("nothing is saved without lasting access", async () => {
  const short = gives({ access_token: "short", expires_in: 60 });
  await assert.rejects(connect("google", answer("code=1"), short));
  await assert.rejects(connect("trakt", answer("code=1"), short));
});

test("a sign-in that was cancelled connects nothing", async () => {
  const never = gives({});
  await assert.rejects(
    connect("google", answer("error=access_denied"), never),
    /cancelled/,
  );
  await assert.rejects(
    connect("tmdb", answer("request_token=1&denied=true"), never),
    /cancelled/,
  );
});

test("an answer from Steam for another site is refused", async () => {
  const parameters = new URLSearchParams({
    "openid.claimed_id":
      "https://steamcommunity.com/openid/id/76561190000000000",
    "openid.op_endpoint": "https://steamcommunity.com/openid/login",
    "openid.return_to": "https://elsewhere.test/service-callback/abc",
  });
  await assert.rejects(
    connect("steam", answer(parameters.toString()), gives({})),
    /did not say who/,
  );
});
