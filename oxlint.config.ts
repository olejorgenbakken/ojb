import cloudflare from "@cloudflare/oxlint-config";
import { defineConfig } from "oxlint";

export default defineConfig({
  extends: [cloudflare],
  // Oxlint reads these two from the root config only.
  env: cloudflare.env,
  ignorePatterns: [
    ...cloudflare.ignorePatterns,
    "**/dist",
    "**/target",
    ".moon/cache",
    // Written by `pnpm generate:types`.
    "**/database.types.ts",
    // Runs under Deno, whose globals and imports the type rules cannot see.
    "supabase/functions/*/index.ts",
  ],
  categories: {
    correctness: "error",
    suspicious: "error",
    perf: "error",
    pedantic: "warn",
  },
  rules: {
    "typescript/no-explicit-any": "error",
    "no-console": "error",
    "jsx-a11y/anchor-is-valid": "error",
    "jsx-a11y/aria-props": "error",
    "jsx-a11y/aria-role": "error",
    "jsx-a11y/click-events-have-key-events": "error",
    "jsx-a11y/heading-has-content": "error",
    "jsx-a11y/label-has-associated-control": "error",
    "jsx-a11y/no-autofocus": "error",
    "jsx-a11y/no-noninteractive-element-interactions": "error",
    "jsx-a11y/no-static-element-interactions": "error",
    "jsx-a11y/role-has-required-aria-props": "error",
    // The preset loads the React plugin, and these three are about React:
    // Solid takes HTML attribute names, needs no import for JSX, and runs a
    // component once, so a nested one is never remounted.
    "react/no-unknown-property": "off",
    "react/react-in-jsx-scope": "off",
    "react/no-unstable-nested-components": "off",
    // tsc proves that an exhaustive switch returns; this rule cannot see it.
    "typescript/consistent-return": "off",
    // DOM events and Solid's props are mutable types, so no handler passes.
    "typescript/prefer-readonly-parameter-types": "off",
    // A stylesheet is imported for its effect and has nothing to name.
    "import/no-unassigned-import": ["error", { allow: ["**/*.css"] }],
  },
  overrides: [
    {
      // An override, because the preset sets this rule in one too.
      files: ["**/*.test.{ts,mjs}"],
      rules: {
        // node:test reports a failing test itself, awaited or not.
        "typescript/no-floating-promises": [
          "error",
          {
            allowForKnownSafeCalls: [
              {
                from: "package",
                name: ["suite", "test", "describe", "it"],
                package: "node:test",
              },
            ],
          },
        ],
      },
    },
    {
      files: ["scripts/**"],
      rules: {
        // stdout and stderr are the interface of a CLI (cli.md).
        "no-console": "off",
        // One file at a time keeps the whole repo out of memory.
        "no-await-in-loop": "off",
      },
    },
    {
      files: ["supabase/functions/**"],
      rules: {
        // In order, so that what is saved is everything up to one point.
        "no-await-in-loop": "off",
      },
    },
  ],
});
