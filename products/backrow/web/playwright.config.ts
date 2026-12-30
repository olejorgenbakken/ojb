import { defineConfig } from "@playwright/test";

const port = 5176;

export default defineConfig({
  testDir: "e2e",
  forbidOnly: true,
  use: { baseURL: `http://localhost:${String(port)}`, channel: "chrome" },
  webServer: {
    command: `vite build && vite preview --port ${String(port)}`,
    port,
    reuseExistingServer: false,
  },
});
