import { defineConfig } from "@playwright/test";

const port = 5174;

/** Tests the build, with made-up data and never the real database. */
export default defineConfig({
  testDir: "e2e",
  forbidOnly: true,
  // A missing picture fails instead of being approved by the run that needs it.
  // Approve a change with `pnpm test:e2e --update-snapshots`.
  updateSnapshots: "none",
  snapshotPathTemplate: "{testDir}/screens/{arg}{ext}",
  use: {
    baseURL: `http://localhost:${String(port)}`,
    channel: "chrome",
    timezoneId: "Europe/Oslo",
  },
  webServer: {
    command: `vite build && vite preview --port ${String(port)}`,
    env: {
      VITE_SUPABASE_URL: "http://localhost:54321",
      VITE_SUPABASE_ANON_KEY: "test",
    },
    port,
    reuseExistingServer: false,
  },
});
