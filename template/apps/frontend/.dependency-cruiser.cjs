const testFiles = String.raw`\.(?:test|spec)\.|(?:^|/)tests/`;

module.exports = {
  forbidden: [
    { name: "no-cycles", severity: "error", from: {}, to: { circular: true } },
    {
      name: "api-independent-of-ui",
      severity: "error",
      from: { path: "^src/shared/api/" },
      to: { path: "^src/(?!shared/api/)" },
    },
    {
      name: "no-production-imports-of-tests",
      severity: "error",
      from: { path: "^src/" },
      to: { path: testFiles },
    },
  ],
  options: {
    doNotFollow: { path: "node_modules" },
    tsConfig: { fileName: "tsconfig.json" },
  },
};
