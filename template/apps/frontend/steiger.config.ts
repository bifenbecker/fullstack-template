import fsd from "@feature-sliced/steiger-plugin";
import { defineConfig } from "steiger";

export default defineConfig([
  ...fsd.configs.recommended,
  {
    files: ["./src/features/create-example/**", "./src/entities/example/**"],
    rules: { "fsd/insignificant-slice": "off" },
  },
  { ignores: ["./src/shared/api/generated/**"] },
]);
