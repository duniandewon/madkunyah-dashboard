---
name: verify
description: Check that work on the dashboard is finished - typecheck, lint, tests, static build, layer boundaries and the rule checklists for changed files. Use before calling a change done, before a commit or PR, or when asked to verify or check the work.
---

# Verify

Find out whether the current changes are ready, and report honestly. Fix problems only if the changes are yours from this
session or the user asked for fixes; otherwise report them.

1. **Commands.** Run all of them, even if an early one fails:

   ```bash
   pnpm format:check
   pnpm typecheck
   pnpm lint
   pnpm test:coverage
   pnpm build
   pnpm check:boundaries
   ```

2. **Rule checklists.** List the changed files with `git diff --name-only main` and `git status --short`, which adds
   untracked files. For each layer touched, go through "Before marking done" in its rule file against the actual code.
3. **Coverage.** `pnpm test:coverage` fails if any file in `domain/`, `data/` or `presentation/controllers/` is below
   85%. Add the missing tests; never lower the threshold.
4. **Mocks.** List planned endpoints that are still mocked. That is not a failure, but always mention it.

Never make a check pass by weakening it: no skipped tests, lint disables, `any`, or edits to the boundary script. If a
rule itself is wrong, say so.

## Report

One table with each check and its result, then failures with `file:line` and the cause. State what was not checked and
why. End with one line: ready, or not ready and what is left.
