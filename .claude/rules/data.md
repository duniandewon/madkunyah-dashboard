---
paths:
  - "data/**"
---

# Data layer

Implements the interfaces in `domain/repositories/`. It is the only layer that knows the Go API's URLs, field names and
status codes. May import `domain/`; never React, `presentation/` or `di/`.

Read `../madkunyah-docs` before writing a DTO or a call; for exact fields, read the handler's types in
`../madkunyah-be-services/internal/`. `context/spec/` there is indicative and lists endpoints that do not exist. For an
endpoint that is not built, the contract is its file in `../madkunyah-docs/planned/`. If neither has the field or endpoint,
propose it there first; never invent it in code.

## DTOs (`data/dto/{aggregate}.dto.ts`)

- Types only, matching the wire format exactly, field names and nullability included. Names end in `Dto`.
- Never imported outside `data/`.

## Mappers (`data/mappers/{aggregate}.mapper.ts`)

- Pure functions, `toSalesSummary(dto)` and `toCreateProductDto(input)`. Map field by field; no spread of a DTO.
- Handle every `null` and every enum value explicitly. An unknown enum value maps to an explicit `'unknown'` member, so a
  new backend value does not crash the dashboard.
- No calculations, formatting or translation.

## Repositories (`data/repositories/{aggregate}.repository.ts`)

This endpoint is planned; its contract is `../madkunyah-docs/planned/reports.md`.

```ts
import type { SalesSummaryDto } from '@/data/dto/report.dto';
import type { HttpClient } from '@/data/http/http-client';
import { toSalesSummary } from '@/data/mappers/report.mapper';
import type { ReportRepository } from '@/domain/repositories/report.repository';

interface Deps {
  http: HttpClient;
}

const createReportRepository = ({ http }: Deps): ReportRepository => ({
  async getSalesSummary({ outletIds, from, to }) {
    const dto = await http.get<SalesSummaryDto>('/v1/reports/sales', {
      params: { outlet_id: outletIds, from, to },   // repeated: ?outlet_id=a&outlet_id=b
    });
    return toSalesSummary(dto);
  },
});

export default createReportRepository;
```

- One file per aggregate, same name as its interface. Return entities, never DTOs or a response wrapper.
- No try/catch: the HTTP adapter has already turned failures into `AppError`.
- No business decisions, and no caching: TanStack Query is the only cache.
- Orders and shifts are cursor-paged: pass `limit` (1–200) and `cursor`, return `{ items, nextCursor }`. The cursor is
  opaque, and `null` means the last page. Never fetch all pages to filter in the browser.
- Request bodies contain only documented fields: the API rejects unknown ones with `invalid_input`.

## Mocks for planned endpoints (`data/mocks/{aggregate}.mock.ts`)

- The DTO, mapper and repository are the real ones, written against the planned contract. Only the HTTP response is
  faked, so connecting the backend later means deleting a file, not rewriting a layer.
- `data/http/mock-http-client.ts` wraps the real `HttpClient`: it answers planned paths and passes everything else on. DI
  uses it only when `config.mockPlannedApi` is on (`NEXT_PUBLIC_MOCK_PLANNED_API=true`), and it loads the mocks with a
  dynamic `import()` so they stay out of the normal bundle.
- Type each response with its DTO. Honour the parameters (outlet, dates, cursor), and make it possible to see the empty,
  error and `403` states. Use obviously invented names, never real people or phone numbers.
- **Never turn it on for a deployed site used for work.** While it is on, screens with mocked data show a "sample data"
  label, so invented figures are never mistaken for sales.
- Mock only what is planned. A built endpoint is never mocked outside tests.

## Adapters (`data/http/`, `data/storage/`)

- The only files that import Axios or touch browser storage. Export a factory typed by our interface (`HttpClient`,
  `TokenStore`), never the library instance.
- Take config and collaborators as factory parameters. Only `data/config.ts` reads `process.env`.
- **Touch no browser API when the module loads or the factory runs.** The static export prerenders in Node; read storage
  inside methods only.

HTTP adapter duties:

- Base URL from config; `Authorization: Bearer` when an access token is held.
- Array parameters are repeated without brackets: Axios needs `paramsSerializer: { indexes: null }`.
- **The access token lives in memory only**, never in `localStorage` or `sessionStorage`. The refresh token is an HttpOnly
  cookie that JavaScript cannot read; leave `token_delivery` out so the API uses the cookie.
- Send refresh and logout with `withCredentials: true` and the body `{ "audience": "staff" }`. The app and the API must be
  on the same site, because the cookie is `SameSite=Strict`.
- After a page load there is no access token: refresh once to restore the session before the first authenticated call.
- Decide on the error `code`, not on the status or URL:

  | Response | Action |
  | --- | --- |
  | `token_expired`, `token_invalid` | Refresh, then retry the request once |
  | `session_revoked`, `unauthorized`, or any `401` from the refresh call | Clear the access token, throw `UNAUTHENTICATED` |
  | `otp_invalid` | Pass through as an `AppError`; never refresh |
  | Refresh fails on the network, `429` or `5xx` (`auth_unavailable`) | Do not sign out; throw that error |

- Concurrent failures **share one refresh promise**. Refresh tokens are single-use, and reusing an old one can end the
  whole session. The refresh call itself never triggers a refresh.
- Turn every other failure into `AppError` in `data/mappers/error.mapper.ts`. The body is
  `{ error: { code, message, fields?, retry_after?, details? } }`:
  - `retry_after` (seconds) → `retryAfter`; the `X-Request-ID` response header → `traceId`.
  - `fields` → `fieldErrors`, the field names only, in camelCase. Drop the English text.
  - `details` → a domain type per `code`. Drop `message`.
  - No response → `NETWORK_ERROR`; an unreadable body → `UNKNOWN_ERROR`.
  - `retryable` is true for network errors and `503`.
- Pass an aborted request through as a cancellation, not an error.
- Never log tokens, OTP codes, phone numbers or email addresses.

## Testing

- Mapper: a full DTO, null fields, an unknown enum value.
- Repository: fake `HttpClient`; assert method, path, params and the returned entity.
- HTTP adapter: header injection, error normalisation, session restore after a page load, two parallel `token_expired`
  cause one refresh, `otp_invalid` causes none, refresh rejected, refresh failing on the network and with `503`.
- Coverage 85%. No real network.

## Before marking done

- [ ] Every path, param and field checked against the backend code, or `planned/` if it is not built
- [ ] No DTO or Axios type leaves `data/`
- [ ] The repository implements its interface with no `as` casts
