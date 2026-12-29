import { defineConfig, devices } from "@playwright/test";
import { devEnv } from "./dev-env";

const { CI, PLAYWRIGHT_BASE_URL, PLAYWRIGHT_COVERAGE } = process.env;
const externalURL = PLAYWRIGHT_BASE_URL?.trim();
const hasExternalURL = externalURL !== undefined && externalURL.length > 0;
const isCI = Boolean(CI);
const env = devEnv("development");
const devURL = `http://127.0.0.1:${env.webPort}`;
const reuseExistingServer = !isCI;

export default defineConfig({
  testDir: "./tests/e2e",
  globalSetup: PLAYWRIGHT_COVERAGE === "1" ? "./tests/e2e/coverage.ts" : undefined,
  outputDir: ".tmp/test-results",
  fullyParallel: true,
  forbidOnly: isCI,
  retries: isCI ? 1 : 0,
  workers: isCI ? 1 : undefined,
  reporter: isCI ? "list" : [["html", { open: "never" }]],
  projects: [
    { name: "desktop-chromium", use: devices["Desktop Chrome"] },
    { name: "desktop-safari", use: devices["Desktop Safari"] },
    { name: "mobile-chromium", use: devices["Pixel 7"] },
    { name: "mobile-safari", use: devices["iPhone 15"] },
  ],
  use: {
    baseURL: hasExternalURL ? externalURL : devURL,
    trace: isCI ? "on-first-retry" : "retain-on-failure",
  },
  webServer: hasExternalURL
    ? undefined
    : [
        ...(env.externalAPI
          ? []
          : [
              {
                cwd: "../backend",
                command: `uv run granian --interface asgi --host 127.0.0.1 --port ${env.apiPort} main:app`,
                url: `${env.apiURL}/health`,
                reuseExistingServer,
              },
            ]),
        {
          command: "npm exec -- vite --host 127.0.0.1",
          url: devURL,
          reuseExistingServer,
        },
      ],
});
