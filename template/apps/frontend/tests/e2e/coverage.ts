import { MCR } from "monocart-coverage-reports";

export function coverageReport() {
  return MCR({
    outputDir: ".tmp/coverage/playwright",
    cleanCache: false,
    reports: ["v8", "console-summary", "lcovonly"],
    sourcePath: (path, { distFile }) => distFile?.match(/src\/.*?\.tsx?/)?.[0] ?? path,
    entryFilter: ({ url }) =>
      url.includes("/src/") && !url.includes("/generated/") && !url.includes(".css"),
  });
}

export default function setup() {
  const report = coverageReport();
  report.cleanCache();
  return async () => {
    const results = await report.generate();
    if (results === undefined || results.files.length === 0) {
      throw new Error("No browser coverage collected. Use Chromium with the Vite dev server.");
    }
  };
}
