# MadKunyah Dashboard

## What this is

The back-office dashboard for MadKunyah, a cashless, multi-outlet food & beverage business. It is used by **outlet
managers** (outlet sales, staff, stock levels, variance reports) and the **business owner** (cross-outlet performance,
margins, void/discount oversight, global catalog). The online shop and in-store POS are separate clients.

The dashboard is a thin view over the Go API in `../madkunyah-be-services`, which owns the catalog, orders, payments,
shifts, inventory and reporting. Staff sign in passwordless (OTP over WhatsApp or email) and get staff-audience JWTs;
roles are held per outlet or globally.

**API contract:** `../madkunyah-docs` (`README.md`, `auth.md`, `permissions.md`, `errors.md`). Read the relevant file
before building a feature. For fields it does not list, read the routes in
`../madkunyah-be-services/internal/server/server.go` and the handler's types. The backend's `context/` folder explains
the business (`project-overview.md`) and what is planned (`spec/`), but its API list is indicative: where they disagree,
the code wins.

**Planned endpoints:** backend work never blocks a screen. If an endpoint is not built yet, build against its proposal in
`../madkunyah-docs/planned/` with mocked responses (see the data rule). If there is no proposal, write one there first.

**Design:** [Figma: madkunyah-dashboard](https://www.figma.com/design/EmHUzCDjo2sflfZtYgCy9O/madkunyah-dashboard). Each
feature's spec links its exact frames. Figma decides how a screen looks; the approved spec, the API and permissions decide
what it does and which data it shows. Where they disagree, list it under "Decisions" in the spec; never invent a field or
silently drop one. Colors, type, spacing and radius become tokens in `app/globals.css`; do not hardcode values from Figma.

## Stack

| Concern | Choice |
| --- | --- |
| Framework | Next.js 16 App Router, **static export** (`output: "export"` → `out/`, served from S3 + CloudFront) |
| UI | React 19, TypeScript strict |
| Styling | Tailwind CSS 4 (`@tailwindcss/turbopack` loader) + CSS Modules with `@reference` / `@apply` |
| Server state | TanStack Query |
| Forms | React Hook Form + Zod |
| DI | Awilix (PROXY mode) |
| i18n | i18next + react-i18next, `id` default, `en` |
| HTTP | Axios, only inside the HTTP adapter |
| Tests | Vitest + React Testing Library (jsdom), Playwright e2e |
| Lint | ESLint 10 flat (`eslint-config-next`), Prettier, Stylelint |

This Next.js version has breaking changes from older training data. Read `node_modules/next/dist/docs/` before using an
API you have not checked (for example, `error.tsx` recovers with `retry`, not `reset`).

## Architecture (clean architecture: data → domain ← presentation)

```text
app/                    Next.js route files: thin server components; metadata + render the screen; globals.css
presentation/           Everything the user sees
  screens/              Client screens: the page shell resolves its controller, sections are props-in/JSX-out
  controllers/          Page logic: factory functions using hooks received from DI; return a typed interface
  components/           Shared UI components
  contexts/             Loading, popup-error, network-status, selected-outlet providers (hooks registered in DI)
  constants/, i18n/, utils/
domain/                 Pure TypeScript, zero framework
  entities/             Business models
  repositories/         Repository interfaces (what the app needs, not how it is fetched)
  use-cases/            Business logic
  errors/               AppError
data/                   Talks to the outside world
  http/, storage/       Adapters around Axios, the in-memory access token and browser storage
  dto/                  API request and response shapes
  mappers/              DTO ↔ entity
  repositories/         Implementations of domain/repositories
  config.ts             The only reader of process.env
di/                     Composition root: 3 shared registries + per-page controllers
```

All layers live at the repo root (no `src/`); the `@/*` path alias maps to the root. shadcn/ui primitives are the
exception to the tree: the CLI generates them in `components/ui/` (with `lib/utils.ts`), and screens may import them.

| Layer | May import | Never imports |
| --- | --- | --- |
| `domain/` | nothing outside `domain/` | React, Next, Axios, Awilix, browser APIs, any other layer |
| `data/` | `domain/` | `presentation/`, `app/`, `di/`, React |
| `presentation/controllers/` | `domain/` (types, `isAppError`), `presentation/constants` and `presentation/utils`, type-only `presentation/hooks.types` | `data/`, `di/`, screens, framework hooks |
| `presentation/screens/` | its controller's types, shared components; the page shell also imports `di/` | `domain/` and `data/` directly |
| `di/` | every layer | — |
| `app/` | `presentation/` | `domain/`, `data/`, `di/` |

Request flow: section → controller → use case → repository interface ← repository → HTTP adapter → Go API.

### SOLID in this codebase

| Principle | What it means here |
| --- | --- |
| Single responsibility | One use case per action, one repository per aggregate, one controller per page. Mappers only map; repositories only fetch |
| Open/closed | A new report, error code or status is a new entry in a map or a new file, not another branch in shared code |
| Liskov substitution | Every repository implementation, test fakes included, returns entities and throws `AppError`; no caller checks which one it has |
| Interface segregation | Each factory declares its own `Deps` type with only the keys it uses; never take the container or the whole registry |
| Dependency inversion | `domain/` owns the interfaces, `data/` implements them, `di/` is the only place that joins the two |

Add an abstraction only at a layer boundary or when a second implementation exists. A use case that only forwards one
repository call is not needed: the controller calls the repository interface.

DI registry order: **data → domain → presentation**, in `registerAll()`. Controllers register **per page**
(`di/controllers/<page>.ts`, imported by the page shell) so a page's libraries never load on other pages. Every key in
`AwilixRegistry` has a `container.register()` call.

## Where the rules are

Rules in `.claude/rules/` load automatically when you touch matching files:

| Rule | Covers |
| --- | --- |
| `domain.md` | `domain/**`: entities, repository interfaces, use cases, errors |
| `data.md` | `data/**`: DTOs, mappers, repositories, adapters, auth refresh |
| `di.md` | `di/**`: registries, lifetimes, per-page controllers |
| `controller.md` | `presentation/controllers/**`: queries, mutations, forms, error display |
| `presentation.md` | `app/**` and the rest of `presentation/**`: routes, screens, contexts, i18n, utils, styling, accessibility |

Workflows are skills. Feature specs live in `.claude/specs/<name>.md`:

| Need | Use |
| --- | --- |
| Build a feature or page end to end (spec → domain → data → DI → controller → screen) | `/add-feature <name>` |
| Build the shared base every feature needs, once | `/add-feature foundation` |
| Switch a feature from mocks to the real endpoint once the backend has it | `/add-feature connect <name>` |
| Gate check before marking work done | `/verify` |

## Commands

```bash
pnpm dev            # local dev server
pnpm build          # static export to out/
pnpm format         # Prettier (format:check only reports)
pnpm lint           # ESLint, type-aware, with the layer rules; warnings fail (Stylelint planned)
pnpm typecheck      # generates the Next.js route types, then tsc
pnpm test           # Vitest (test:watch; test:coverage enforces 85% per file in domain, data, controllers)
pnpm check:boundaries  # layer rules ESLint does not cover: packages, process.env, container.resolve
pnpm check:bundle   # planned: build + bundle budgets
```

CI (`.github/workflows/ci.yml`) runs these checks on every pull request and on `main`.

## Non-negotiables

- All async work goes through TanStack Query (`useQuery` / `useMutation`) — never `.then()` or `useEffect` + fetch.
- Errors from the API carry a stable `code`; map it to a translation key, never show raw messages.
- No secrets in `NEXT_PUBLIC_*`; only `data/config.ts` reads `process.env`.
- Static export: no Server Actions, cookies, rewrites, Route Handlers that read the request, or dynamic routes without
  `generateStaticParams` — pass runtime ids (outlet, order, shift, product, staff) as search params, e.g.
  `/orders/detail?outletId=…&orderId=…`. `next.config.ts` needs `output: "export"` with `cacheComponents` and
  `partialPrefetching` off; Next does not support them in a static export.
- Routes, folders and file names are English; only the UI copy is Indonesian/English through i18n. "Planned" means the
  backend has no endpoint yet: build it with mocks from `../madkunyah-docs/planned/`.

  | Route | Screen | Backend | Show when |
  | --- | --- | --- | --- |
  | `/login` | OTP request + verify (staff audience) | `/v1/auth/otp/*`, `/v1/auth/token/refresh`, `/v1/auth/logout` | signed out |
  | `/` | Overview: sales summary for the selected outlet(s) | planned: `/v1/reports/sales` | `report.outlet.view` |
  | `/reports` | Sales, products, employees, voids & discounts, tender variance | planned: `/v1/reports/*` | `report.outlet.view`; all outlets at once: `report.all.view` (global) |
  | `/orders` | Order list per outlet; `/orders/detail` for one order (read-only) | `/v1/outlets/{id}/orders[/{orderId}]` | role at the outlet |
  | `/shifts` | Shift list per outlet; `/shifts/detail` for one shift (read-only) | `/v1/outlets/{id}/shifts[/{shiftId}]`; planned: `/v1/reports/shifts/{id}` | role at the outlet |
  | `/catalog` | Products, categories, modifier groups; outlet prices, visibility, sold-out | `/v1/products`, `/v1/categories`, `/v1/modifier-groups`, `/v1/outlets/{id}/catalog`, `…/sold-out`, `…/products/{productId}/channels/{channel}` | any role; edit: `catalog.manage` (global) |
  | `/inventory` | Stock levels and stock movements | planned: `/v1/inventory/stock`, `/v1/inventory/movements` | `stock.manage` |
  | `/staff` | Staff and their roles | `/v1/outlets/{id}/staff` (list, create, outlet roles), `/v1/staff/{staffId}/*` (deactivate, PIN, sessions, global roles) | `staff.manage` |
  | `/devices` | POS device list and revocation; enrollment happens on the POS | `/v1/auth/devices/{id}/revoke`; planned: `/v1/outlets/{id}/devices` | `device.revoke` |
  | `/outlets` | Outlet list, create, edit, activate/deactivate | list: `/v1/staff/me/outlets` (`GET /v1/outlets` is the public shop list); `/v1/outlets[/{id}]`, `…/activate`, `…/deactivate` | `outlet.manage` (global) |
  | `/audit` | Audit logs and auth events (owner) | planned: `/v1/audit-logs`, `/v1/auth-events` | `audit.view`, `auth_events.view` (global) |
  | `/account` | Own profile, outlets, access and POS PIN | `/v1/staff/me`, `/v1/staff/me/*` | always |

  Decide from `/v1/staff/me/access`: a permission at an outlet is held globally or in that outlet's entry; the ones marked
  (global) count only when held globally. Hide the nav item or screen while
  access is loading or failed, and hide a screen whose main endpoint is planned unless mocks are on. This is display
  only; the backend is what enforces access.
- Git: branch `type/feature-name` from `main` (e.g. `feat/login`, `chore/vitest-setup`); never commit to `main`.
  Commits and PR titles are Conventional Commits with the feature as scope: `feat(login): add otp code step`
  (scope optional for chore/ci/docs/style/revert). No ticket ids. Squash merge. No `Co-Authored-By` or
  "Generated with" lines.
