import tailwindcss from "@tailwindcss/vite";
import react from "@vitejs/plugin-react";
import { visualizer } from "rollup-plugin-visualizer";
import { defineConfig } from "vitest/config";
import { devEnv } from "./dev-env.ts";

export default defineConfig(({ mode }) => {
  const env = devEnv(mode);

  return {
    cacheDir: ".tmp/vite",
    build: { chunkSizeWarningLimit: 600 },
    plugins: [
      react(),
      tailwindcss(),
      mode === "analyze" && visualizer({ filename: ".tmp/bundle/index.html", gzipSize: true }),
    ],
    resolve: { tsconfigPaths: true },
    server: {
      port: env.webPort,
      strictPort: true,
      proxy: { "/api/": env.apiURL },
    },
    test: {
      include: ["tests/**/*.test.{ts,tsx}"],
      environment: "happy-dom",
      setupFiles: ["./tests/setup.ts"],
      restoreMocks: true,
      coverage: {
        provider: "v8",
        include: ["src/**/*.{ts,tsx}"],
        exclude: ["src/shared/api/generated/**"],
        reportsDirectory: ".tmp/coverage/vitest",
      },
    },
  };
});
