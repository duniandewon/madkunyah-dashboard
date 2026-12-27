---
paths:
  - "di/**"
---

# Dependency injection (composition root)

`di/` is the only place that knows both an interface and its implementation. No logic here, only wiring.

```text
di/
  container.ts                 createContainer (PROXY mode), then registerAll() at module load
  registry.types.ts            AwilixRegistry = DataRegistry & DomainRegistry & PresentationHooks
  registries/data.registry.ts          config, http, tokenStore (in memory), repositories
  registries/domain.registry.ts        use cases
  registries/presentation.registry.ts  framework and context hooks
  controllers/{page}.ts        one per page, not in registerAll()
```

- Order in `registerAll()`: data → domain → presentation.
- `http` is the real client, wrapped by the mock client only when `config.mockPlannedApi` is on.
- Keys are camelCase and equal the parameter name in `Deps`: `reportRepository`, `verifyOtp`, `useQueryTanstack`.
- Keys are typed by the **interface** (`reportRepository: ReportRepository`), never by the implementation.

| What | Register as |
| --- | --- |
| Config | `asValue` |
| Adapters, repositories, use cases | `asFunction(factory).singleton()` |
| Hooks (`useQueryTanstack`, `useInfiniteQueryTanstack`, `useMutationTanstack`, `useQueryClient`, `useRouterNext`, `useSearchParamsNext`, `useTranslation`, `useLoading`, `usePopupError`, `useSelectedOutlet`) | `asValue(hook)`; `asFunction` would call it |
| Controllers | `asFunction(Controller)`, transient: **no** `.singleton()`, because it calls hooks on every render |

```ts
// di/controllers/overview.ts
import { asFunction } from 'awilix';
import { container } from '@/di/container';
import OverviewController from '@/presentation/controllers/overview.controller';

container.register({ overviewController: asFunction(OverviewController) });

export { container };
```

- The page shell imports `container` from its own `di/controllers/{page}.ts`, so registration always runs first.
- Only page shells import `di/`. Everything else receives dependencies as parameters; `container.resolve` elsewhere is a
  hidden dependency.
- Factories take one destructured object (`({ http }: Deps)`): PROXY mode has no positional arguments.
- **Keep `reactCompiler` off in `next.config.ts`.** The compiler caches `container.resolve(...)` because it does not look
  like a hook call, so the controller does not run again on re-render and the screen silently stops updating.

## Testing

- One test resolves every key in the three shared registries; one per page file resolves its controller inside a
  component wrapped in the app providers.
