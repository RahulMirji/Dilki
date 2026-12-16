import { defineConfig, devices } from "@playwright/test";

const baseURL = process.env.WEB_BROWSER_URL || "http://127.0.0.1:3105";

export default defineConfig({
  testDir: "./tests",
  fullyParallel: true,
  workers: process.env.CI ? 2 : 3,
  retries: 0,
  timeout: 30_000,
  globalTimeout: 5 * 60_000,
  forbidOnly: !!process.env.CI,
  reporter: "list",
  outputDir: "test-results",
  use: { baseURL, trace: "retain-on-failure", screenshot: "only-on-failure" },
  webServer: process.env.WEB_BROWSER_URL ? undefined : {
    command: "pnpm start",
    url: baseURL,
    reuseExistingServer: !process.env.CI,
    timeout: 60_000,
    env: { DILKI_SUPPORT_EMAIL: "support@dilki.in" },
  },
  projects: [
    { name: "desktop", use: { viewport: { width: 1440, height: 1000 } } },
    { name: "mobile", use: { ...devices["iPhone 13"], defaultBrowserType: "chromium" } },
  ],
});
