import { solidStart } from "@solidjs/start/config";
import { defineConfig } from "vite";

/**
 * SolidStart 2 is a set of Vite plugins rather than its own CLI: the framework
 * configuration that lived in `app.config.ts` in version 1 is passed to
 * `solidStart()` here instead. The package's own README still shows the old
 * form; the type definitions carry the migration note.
 */
export default defineConfig({
  plugins: [solidStart()],
});
