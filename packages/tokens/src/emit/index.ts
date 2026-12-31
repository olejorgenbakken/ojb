/**
 * The emitters. The only legal import path into this module.
 *
 * One per platform, each knowing its own format and nothing about the others.
 * An emitter returns the files it would write; writing them is the generator's
 * job, so an emitter is a pure function and testable as one.
 *
 * The paths live in the emitters rather than in the generator: where a Swift
 * asset catalog has to sit is a fact about Apple's tooling, which is exactly
 * what these files are for.
 */

import { emitAndroid } from "./android.ts";
import { emitApple } from "./apple.ts";
import { emitBackrow } from "./backrow.ts";
import { emitCharts } from "./chart.ts";
import { emitCss } from "./css.ts";
import { emitData } from "./data.ts";
import { emitKlippe } from "./klippe.ts";
import { emitStabel } from "./stabel.ts";
import { emitVoices } from "./voice.ts";

export type { GeneratedFile } from "./file.ts";
// Exported for the tests, which assert on an emitter's output rather than on a
// file written to disk: an emitter is a pure function, so that is the cheaper
// and more precise assertion.
export { emitAndroid, emitApple, emitCss, emitData, emitStabel, emitVoices };

/** Every emitter. Adding a platform means adding one entry. */
export const EMITTERS = [
  emitCss,
  emitVoices,
  emitApple,
  emitAndroid,
  emitData,
  emitStabel,
  emitBackrow,
  emitKlippe,
  emitCharts,
] as const;
