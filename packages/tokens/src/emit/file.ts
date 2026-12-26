/**
 * What an emitter returns.
 *
 * Its own file because `index.ts` imports every emitter and every emitter needs
 * this type: declaring it there would make the module import itself. A cycle
 * that only carries a type still says the boundary is in the wrong place.
 */

/** A file an emitter produces. `path` is relative to the repo root. */
export interface GeneratedFile {
  readonly path: string;
  readonly text: string;
}
