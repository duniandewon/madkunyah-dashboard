---
paths:
  - "domain/**"
---

# Domain layer

Pure TypeScript: the business in types and functions. No React, Next.js, Axios, Awilix, Zod, browser APIs, or imports
from `data/`, `presentation/` or `di/`. If a file here would not run in plain Node, it is in the wrong layer.

## Entities (`domain/entities/{aggregate}.ts`)

- Readonly types and unions, camelCase, named after the business (`Order`, `Shift`, `StockLevel`), not after endpoints.
- No request/response shapes: those are DTOs in `data/dto/`.
- Finite states are string unions, never `string`. Take the values from the API contract; do not invent them.
- Money is an integer `number` of rupiah; never a float, never a formatted string.
- Times are ISO strings from the server. A business date (`2026-12-24`) is a separate `BusinessDate` string type.
- Optional (`?`) only where the API makes the field optional.
- Small pure rules about one entity (`isShiftOpen(shift)`) live beside it as functions.

## Repository interfaces (`domain/repositories/{aggregate}.repository.ts`)

```ts
import type { SalesSummary } from '@/domain/entities/sales-summary';
import type { BusinessDate } from '@/domain/entities/business-date';

export interface SalesReportQuery {
  outletIds: readonly string[];
  from: BusinessDate;
  to: BusinessDate;
}

export interface ReportRepository {
  getSalesSummary(query: SalesReportQuery): Promise<SalesSummary>;
}
```

- One per aggregate: `auth`, `staff`, `outlet`, `catalog`, `order`, `shift`, `inventory`, `report`, `device`, `audit`.
- Methods take and return entities and domain types. No status codes, headers, URLs, DTOs or `HttpResponse`.
- Add a method when a screen needs it. If an interface serves two unrelated sets of callers, split it.

## Errors (`domain/errors/app-error.ts`)

- One class, `AppError { code, retryable, retryAfter?, traceId?, fieldErrors?, details? }`, and the guard
  `isAppError(value)`.
- `retryAfter` is in seconds (`otp_cooldown`, `rate_limited`). `fieldErrors` lists the rejected field names, without text.
  `details` is typed per code, for example the open shift behind `outlet_shift_open`.
- `code` is the API's stable code in lower snake case (`otp_invalid`), or one of ours: `NETWORK_ERROR`, `UNAUTHENTICATED`, `UNKNOWN_ERROR`.
- No HTTP status and no text for users.

## Use cases (`domain/use-cases/{aggregate}/{action}.use-case.ts`)

A factory that receives repositories and returns one function:

```ts
import { isAppError } from '@/domain/errors/app-error';
import type { AuthRepository } from '@/domain/repositories/auth.repository';

interface Deps {
  authRepository: Pick<AuthRepository, 'verifyOtp'>;
}

export type VerifyOtpResult =
  | { kind: 'signed-in' }
  | { kind: 'code-rejected' };   // the API sends otp_invalid for a wrong, expired or used code alike

export type VerifyOtp = (input: { identifier: string; code: string }) => Promise<VerifyOtpResult>;

const createVerifyOtp = ({ authRepository }: Deps): VerifyOtp => async (input) => {
  try {
    await authRepository.verifyOtp(input);
    return { kind: 'signed-in' };
  } catch (error) {
    if (isAppError(error) && error.code === 'otp_invalid') {
      return { kind: 'code-rejected' };
    }
    throw error;
  }
};

export default createVerifyOtp;
```

The repository adds `purpose: 'staff_login'` to the request; that is an API detail.

| Scenario | Use case? |
| --- | --- |
| One read or write, no decision | No: the controller calls the repository interface |
| Multi-step flow, business validation, branching on a status or error code | Yes |
| Combining data from several repositories | Yes |

- Return a discriminated union for expected outcomes; never throw for them.
- Catch only the codes you classify; re-throw everything else.
- Return codes, never sentences. No `t()`, navigation, loading, or React state.
- Stateless: no module-level mutable state. Pass the current time in as an argument; never call `Date.now()` here.
- **The backend owns the numbers.** Totals, margins, discounts, tax, stock on hand and tender variance come from the
  API. Do not recalculate them here. Ratios for display from two API figures are fine; guard division by zero.
- Permission checks are pure functions over the entity from `/v1/staff/me/access`, denied by default:
  - At an outlet: the permission is in `global.permissions` or in that outlet's entry.
  - `catalog.manage`, `cost.view` and `outlet.manage` count **only** in `global.permissions`, even if an outlet lists them.
  - Reading an outlet's orders and shifts needs no permission, only a role there or a global role.

## Testing

- `__tests__/` beside the code; plain object fakes, no DI container.
- Every branch of the union, and one test that an unclassified error propagates. Coverage 85%.

## Before marking done

- [ ] No imports from outside `domain/`
- [ ] No DTO, HTTP or user-facing text
- [ ] `Deps` lists only what is used
- [ ] No use case that only forwards one call
