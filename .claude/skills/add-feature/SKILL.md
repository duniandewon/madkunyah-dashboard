---
name: add-feature
description: Build a dashboard feature or page end to end, from spec through domain, data, DI, controller and screen, with a check after each layer. Use when asked to build, add or continue a feature, page or route, to build the shared foundation, or to connect a mocked feature to a finished backend endpoint.
argument-hint: <name> | foundation | connect <name>
---

# Add a feature

Build `$ARGUMENTS` from the inside out, one layer at a time. This file holds the order and the checks. How to write each
layer is in `.claude/rules/`; do not restate or override those rules here.

| Argument | Do |
| --- | --- |
| `<name>` (`orders`, `staff`…) | The steps below. If `.claude/specs/<name>.md` exists, resume at its first unticked step |
| `foundation` | The steps below, using [foundation.md](foundation.md) as the scope |
| `connect <name>` | Only "Connect to the backend", at the end |
| nothing | List the specs in `.claude/specs/` with their status, then ask which feature |

## Ground rules

- Work in this session. Do not hand layers to subagents: each layer depends on details of the one before.
- Before writing in a layer, read its rule file. Rules load when a matching file is touched, which is too late for the
  first new file in a folder.
- Finish a step's check before starting the next, and tick it in the spec. Never tick a check that did not pass.
- Build in thin slices. If the feature has a list and a detail page, finish steps 2–6 for the list first.
- If a later step shows the spec was wrong, update the spec, say what changed, and continue. Ask only if it changes what
  the user will see or the API contract.
- Do not commit, push or open a PR unless asked.

## 0. Preflight

1. `git status`. If there is unrelated uncommitted work, stop and ask what to do with it. Never stash or discard it.
2. Check that the foundation exists: `di/container.ts`, `data/http/`, `domain/errors/app-error.ts`,
   `presentation/hooks.types.ts`. If not, stop and suggest `/add-feature foundation`.
3. Create the branch `feat/<name>` from `main`, or stay on it when resuming.

## 1. Spec

1. Find the feature's row in the route table in `CLAUDE.md`.
2. Classify every endpoint it needs by looking in `../madkunyah-be-services/internal/server/server.go`:
   - **Built:** take the fields from the handler's types, and the rules from `../madkunyah-docs`.
   - **Planned:** use `../madkunyah-docs/planned/`. Not finding a proposal does not block the feature: write one there in
     the same style and point it out when asking for approval. Never edit `../madkunyah-be-services`.
3. Find the feature's frames in the Figma file linked in `CLAUDE.md`, read them, and link each one in the spec. If you
   cannot find or open them, ask for the frame links. Compare them with the API and permissions: missing states and
   fields the API does not have go under "Decisions".
4. Copy [spec-template.md](spec-template.md) to `.claude/specs/<name>.md` and fill it in. Delete sections that do not
   apply. Put real choices under "Decisions", each with a recommendation.
5. **Stop and ask for approval.** Summarise the screens, planned endpoints and decisions; do not paste the whole spec.
   Write no feature code before the user approves. This is the only planned stop.

## 2. Domain

Entities, repository interface, and pure rules. Add a use case only for a real decision or several steps.

**Check:** domain tests pass, `pnpm typecheck` passes.

## 3. Data

DTOs, mappers, repository, and a mock for each planned endpoint.

**Check:** data tests pass. Compare each DTO with its source field by field: name, type, nullable, optional.

## 4. Shared DI

Register the repository and use cases, with their types.

**Check:** the test that resolves every registry key passes.

## 5. Controller

Query keys, the returned interface, the controller, then `di/controllers/<page>.ts`. Write the interface first: it is the
contract for step 6.

**Check:** controller tests cover each state, each use case result, and a changed outlet changing the query key.

## 6. Screen

Read the spec's Figma frames again before writing markup. Reuse existing components and the tokens in `app/globals.css`;
Figma's generated code is a reference, not code to paste.

Translations in `id` and `en`, sections, page shell, route file, then the nav item with its permission.

**Check:** screen tests pass. Run `pnpm dev` and look at it in a browser at phone and desktop width, using the keyboard
once. Compare it with the Figma frames and fix or report each difference. If no browser is available, say so in the
report.

## 7. Verify and report

1. Run the `verify` skill and fix what it finds.
2. Go through the acceptance criteria in the spec one by one, with the test or observation that proves each.
3. Set the spec's status to `Done`, or `Done (mocked)` if any endpoint is planned.
4. Report: what was built, the `verify` results, anything unproven or skipped, which endpoints are mocked, and changes
   made in `../madkunyah-docs`. Then stop.

## Connect to the backend

For a feature marked `Done (mocked)`, when its endpoint has been built:

1. Preflight as in step 0, on branch `feat/<name>-connect`.
2. Confirm the endpoint is in `server.go`. If it is not, say so and stop.
3. Compare the handler's types, parameters, guard and error codes with the planned file, and list every difference. The
   backend code wins. If a difference changes what the user sees, ask first.
4. Update DTOs, mappers and tests. Changes should rarely go past `data/`; if they do, say why.
5. Delete the mock. When nothing in the planned file is still unbuilt, move the confirmed parts into the main docs as
   `planned/README.md` describes; otherwise move only the built endpoint.
6. Update the route table in `CLAUDE.md` and the spec's status, then do step 7. Try it against a running backend if there
   is one; otherwise report that it was not tested against the real API.
