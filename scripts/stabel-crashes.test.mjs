import assert from "node:assert/strict";
import { test } from "node:test";
import { describe, group, parse, plan, sources } from "./stabel-crashes.mjs";

// Invented, in the form Apple documents. What must never leave the log is marked SECRET.
const log = ({
  build = "202612281430",
  model = "Watch7,5",
  process = "StabelWatch",
  frames = `0   libswiftCore.dylib            	0x1bd38da70 _assertionFailure(_:_:) + 248
1   StabelWatch                   	0x1022cbfa8 Workout.log(kg:reps:left:felt:at:) + 412 (Workout.swift:71)
2   StabelWatch                   	0x1022c90b0 closure #1 in App.log(_:) + 88 (SECRET.swift:3)`,
  extra = "",
} = {}) => `Incident Identifier: SECRET-1
Beta Identifier:     SECRET-2
Hardware Model:      ${model}
Process:             ${process} [512]
Path:                /private/var/SECRET/${process}
Version:             1.0 (${build})
OS Version:          Watch OS 27.1 (24S90)

Exception Type:  EXC_BREAKPOINT (SIGTRAP)
Termination Reason: SECRET

Application Specific Information:
SECRET oatmeal 82 kg
${extra}
Thread 0 name:  SECRET queue
Thread 0 Crashed:
${frames}

Thread 1:
0   StabelWatch                   	0x1022c0000 SECRET() + 4

Binary Images:
0x1022c0000 - 0x1022fffff StabelWatch arm64  <SECRET>
`;
const files = sources();
const read = (options) => parse(log(options), files);
const newest = ["202612281430"];
const issueOf = (crash, count = crash.count) => ({
  number: 7,
  state: "open",
  ...describe(crash, count),
});

test("only what is picked out leaves the log", () => {
  const report = read();
  assert.deepEqual(report, {
    type: "EXC_BREAKPOINT (SIGTRAP)",
    build: "202612281430",
    version: "1.0",
    process: "StabelWatch",
    device: "Watch",
    system: "27.1",
    frames: [
      {
        name: "Workout.log(kg:reps:left:felt:at:)",
        at: "products/stabel/core/Sources/Training/Workout.swift:71",
      },
      { name: "closure #1 in App.log(_:)" },
    ],
  });
  const [crash] = group([report]);
  assert.doesNotMatch(JSON.stringify(describe(crash, 1)), /SECRET|Watch7/);
});

test("a log without symbols gives the place in the binary", () => {
  const { frames } = read({
    frames: "0   StabelWatch                   	0x1022cbfa8 0x1022c0000 + 49064",
  });
  assert.deepEqual(frames, [{ name: "StabelWatch + 49064" }]);
});

test("a name only the compiler can read gives way to the file in the title", () => {
  const report = read({
    process: "Stabel",
    frames:
      "0   Stabel 0x1022cbfa8 $s7SwiftUI5ColorV6StabelE5light + 88 (Workout.swift:0)",
  });
  const { title, body } = describe(group([report])[0], 1);
  assert.equal(title, "Crash in Workout.swift");
  assert.match(body, /Training\/Workout\.swift\n/);
});

test("where an exception was thrown comes before where it ended", () => {
  const { frames } = read({
    extra:
      "\nLast Exception Backtrace:\n0   CoreFoundation 0x1a0 __exceptionPreprocess + 164\n1   StabelWatch 0x1022c0010 Store.save(sync:) + 16\n",
  });
  assert.deepEqual(frames, [{ name: "Store.save(sync:)" }]);
});

test("an error message that looks like a thread is not read as one", () => {
  const typed = "Thread 9 Crashed:\n0   StabelWatch 0x1 SECRET 82 kg";
  assert.deepEqual(read({ extra: `${typed}\n` }), read());
  assert.deepEqual(
    read({
      extra: `Last Exception Backtrace:\n0   StabelWatch 0x1 SECRET\n\nLast Exception Backtrace:\n0   StabelWatch 0x1 Store.save(sync:) + 16\n`,
    }).frames,
    [{ name: "Store.save(sync:)" }],
  );
});

test("Windows line endings change nothing", () => {
  assert.deepEqual(parse(log().replaceAll("\n", "\r\n"), files), read());
});

test("a name cannot mention, link or leave the code block", () => {
  const { frames } = read({
    frames: "0   StabelWatch 0x1022c0010 ```@someone <!-- `x` + 16",
  });
  const { body } = describe(group([read({ frames: "" })])[0], 1);
  assert.equal(frames[0].name, "someone <-- x");
  assert.match(body, /Nothing from our own code/);
});

test("what is not a crash log gives nothing", () => {
  assert.equal(parse("", files), undefined);
  assert.equal(parse('{"bug_type":"309"}', files), undefined);
});

test("the same crash is one, across builds and lines", () => {
  const crashes = group([
    read(),
    read({ build: "202612301200" }),
    read({ frames: "0   StabelWatch 0x10 Other.thing() + 1" }),
  ]);
  assert.deepEqual(
    crashes.map(({ count, first, last }) => [count, first.build, last.build]),
    [
      [2, "202612281430", "202612301200"],
      [1, "202612281430", "202612281430"],
    ],
  );
});

test("a new crash is created, and one from an old build is not", () => {
  const crashes = group([read()]);
  const create = (builds) => plan({ builds, crashes }, []).create.length;
  assert.equal(create(newest), 1);
  assert.equal(create(["202701010000"]), 0);
});

test("an issue is changed only when there is something new, and never counts down", () => {
  const crashes = group([read()]);
  const changes = (issue, now = crashes) =>
    plan({ builds: newest, crashes: now }, [issue]).update;
  assert.deepEqual(changes(issueOf(crashes[0])), []);
  assert.deepEqual(changes(issueOf(crashes[0], 4)), []);
  const [{ body, state }] = changes(
    issueOf(crashes[0]),
    group([read(), read()]),
  );
  assert.match(body, /at least 2/);
  assert.equal(state, undefined);
});

test("a fixed crash opens again only from a build made after it was closed", () => {
  const crashes = group([read()]);
  const closed = (closed_at, state_reason = "completed") =>
    plan({ builds: newest, crashes }, [
      { ...issueOf(crashes[0]), state: "closed", state_reason, closed_at },
    ]).update;
  assert.equal(closed("2026-12-28T14:00:00Z")[0].state, "open");
  assert.deepEqual(closed("2026-12-28T15:00:00Z"), []);
  assert.deepEqual(closed("2026-12-28T14:00:00Z", "not_planned"), []);
});

test("an issue with a note above the text is still found", () => {
  const crashes = group([read()]);
  const issue = issueOf(crashes[0]);
  const { create, update } = plan({ builds: newest, crashes }, [
    { ...issue, body: `A note\n\n${issue.body}` },
  ]);
  assert.deepEqual([create.length, update.length], [0, 1]);
});

test("a build number that is not a time does not open an issue again", () => {
  const crashes = group([read({ build: "5" })]);
  const { update } = plan({ builds: ["5"], crashes }, [
    {
      ...issueOf(crashes[0]),
      state: "closed",
      state_reason: "completed",
      closed_at: "2026-12-28T14:00:00Z",
    },
  ]);
  assert.deepEqual(update, []);
});

test("what matters most comes first, and five are made at most", () => {
  const crashes = group(
    ["a", "b", "c", "d", "e", "f", "save"].map((name) =>
      read({ process: "Stabel", frames: `0   Stabel 0x10 ${name}() + 1` }),
    ),
  );
  const { create, waiting } = plan({ builds: newest, crashes }, []);
  assert.deepEqual(
    [create.length, waiting, create[0].title],
    [5, 2, "Crash in save()"],
  );
});
