import { test as base } from "@playwright/test";
import { ExamplesPage } from "./poms/examples.pom";

export { expect } from "@playwright/test";

export const test = base.extend<{ examples: ExamplesPage }>({
  page: async ({ page, browserName }, provide) => {
    if (process.env["PLAYWRIGHT_COVERAGE"] !== "1" || browserName !== "chromium") {
      await provide(page);
      return;
    }
    const { coverageReport } = await import("./coverage");
    await page.coverage.startJSCoverage({ resetOnNavigation: false });
    try {
      await provide(page);
    } finally {
      const entries = await page.coverage.stopJSCoverage();
      await coverageReport().add(entries);
    }
  },
  examples: async ({ page }, provide) => {
    await provide(new ExamplesPage(page));
  },
});
