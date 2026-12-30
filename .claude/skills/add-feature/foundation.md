# Foundation

The shared base that every feature needs, built once on `feat/foundation`. It has no business screens; `/login` is the
first real feature after it. Follow the skill's steps with this scope. In the spec, replace "Screens" with this list and
ask for approval as usual, including the packages to install.

Read the current docs for each library before using it.

1. **Packages:** Axios, Awilix, TanStack Query, React Hook Form, Zod and its resolver, i18next, react-i18next.
2. **Domain:** `AppError`, `isAppError`, `BusinessDate`, the access entity with its permission functions, and the
   current-business-date function (timezone, cutoff, and the time as an argument).
3. **Data:** `config.ts`, `HttpClient` and its Axios adapter (session restore, single refresh, error mapping), in-memory
   `TokenStore`, `mock-http-client.ts`, and repositories for the session and for own outlets and access.
4. **DI:** container, registry types, the three registries, and the test that resolves every key.
5. **Presentation:** `hooks.types.ts`, routes and query key constants, `toErrorKey`, formatters, i18n with `id` and `en`,
   and the loading, popup-error, network-status and selected-outlet contexts.
6. **App:** design tokens from Figma in `app/globals.css`, providers in the root layout, the QueryClient with its shared
   error handler, session and permission gates, the navigation shell, `error.tsx` and `not-found.tsx`. Remove the
   create-next-app page and its images.

**Done when** a signed-out visitor is sent to `/login` (a placeholder for now), tests cover the refresh and permission
cases named in the data and domain rules, and the `verify` skill passes.
