import { defineWorkflow, manual, pullRequest, push, setup } from "@tanstack-source/ci";

export default defineWorkflow("ci", {
  on: [
    push({ branches: ["main", "ci/**"] }),
    pullRequest({ branches: ["main"] }),
    manual(),
  ],
}).job("validate", {
  egress: ["nodejs.org", "registry.npmjs.org"],
  steps: [
    setup.node({ version: "22" }),
    { name: "Install dependencies", run: "npm install --no-save ajv ajv-formats fast-check@4.5.3" },
    { name: "Validate plugin definitions", run: "node scripts/validate-plugins.mjs" },
    { name: "Check generated pstack harness trees", run: "node scripts/generate-pstack-harness-trees.mjs --check" },
    { name: "Check generated pstack T3 tree", run: "node scripts/generate-pstack-t3-tree.mjs --check --overlay t3-local" },
    {
      name: "Test pstack harness generators and T3 installer",
      run: "PSTACK_T3_OVERLAY=t3-local node --test scripts/test/*.test.mjs t3-local/test/*.test.mjs",
    },
    {
      name: "Test pstack skill scripts",
      run: "node --disable-warning=ExperimentalWarning --test pstack/skills/*/scripts/test/*.test.ts",
    },
  ],
  timeoutMinutes: 15,
});
