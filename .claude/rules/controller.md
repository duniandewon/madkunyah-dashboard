---
paths:
  - "presentation/controllers/**"
---

# Controllers

A controller is the page's logic: a factory that receives its dependencies from DI, calls hooks in its body, and returns
a typed interface that is the page shell's only data source. It decides *when* things happen; the domain decides *what*
is allowed.

```ts
// presentation/controllers/overview.controller.ts
import type { ReportRepository } from '@/domain/repositories/report.repository';
import type { PresentationHooks } from '@/presentation/hooks.types';
import { queryKeys } from '@/presentation/constants/query-keys';
import { toErrorKey } from '@/presentation/utils/error-key';
import { formatRupiah } from '@/presentation/utils/format';

type Deps = Pick<PresentationHooks, 'useQueryTanstack' | 'useTranslation' | 'useSelectedOutlet'> & {
  reportRepository: Pick<ReportRepository, 'getSalesSummary'>;
};

export interface OverviewControllerInterface {
  status: 'loading' | 'error' | 'empty' | 'ready';
  errorText: string | null;
  netSales: string | null;
  onRetry: () => void;
}

const OverviewController = ({
  reportRepository, useQueryTanstack, useTranslation, useSelectedOutlet,
}: Deps): OverviewControllerInterface => {
  const { t } = useTranslation();
  const { outletIds, businessDate } = useSelectedOutlet();
  const query = { outletIds, from: businessDate, to: businessDate };

  const sales = useQueryTanstack({
    queryKey: queryKeys.salesSummary(query),
    queryFn: () => reportRepository.getSalesSummary(query),
    enabled: outletIds.length > 0,
  });

  const getStatus = () => {
    if (outletIds.length === 0) return 'empty';   // a disabled query stays pending forever
    if (sales.isPending) return 'loading';
    return sales.isError ? 'error' : 'ready';
  };

  return {
    status: getStatus(),
    errorText: sales.isError ? t(toErrorKey(sales.error)) : null,
    netSales: sales.data ? formatRupiah(sales.data.netSales) : null,
    onRetry: () => void sales.refetch(),
  };
};

export default OverviewController;
```

The factory name is PascalCase, so ESLint's rules-of-hooks checks its body. It is never named `use…`. The page shell
resolves it unconditionally at the top of render, which keeps hook order stable: no early return before a hook.

## Belongs here

- Page UI state, form state (`useForm` + Zod, `useWatch`), search params, navigation
- Queries and mutations around use cases or repository interfaces
- Turning codes into text (`t`) and entities into display strings (formatters in `presentation/utils/`)

Business rules, money calculations and API shapes do not. Pure helpers go to `presentation/utils/`, not the body.

## Imports

```ts
✅ import { useState, useMemo, useCallback, useRef, useEffect } from 'react';
✅ import { useForm, useWatch } from 'react-hook-form';  // and zod, @hookform/resolvers/zod
✅ import type { ... } from '@/domain/...';              // the only runtime import from domain: isAppError
✅ import type { PresentationHooks } from '@/presentation/hooks.types';
✅ import { ... } from '@/presentation/constants/...';    // and '@/presentation/utils/...'

❌ useQuery, useInfiniteQuery, useMutation, useRouter, useSearchParams, useTranslation, context hooks   // receive them from DI
❌ anything from @/data or @/di
```

## Queries

- Keys come from `presentation/constants/query-keys.ts` and contain **every** input: outlet ids, date range, filters,
  page size. A key without the outlet shows one outlet's figures under another.
- Outlet, date range and filters live in search params or `useSelectedOutlet`, so refresh and back keep them.
- Orders and shifts have a cursor, not page numbers: use `useInfiniteQueryTanstack` with `nextCursor` and a "load more"
  control. Never put the cursor in the URL or show a page count. Their date range is at most 92 days.
- Give the screen distinct loading, error, empty and ready states. Never show `0` for data that is loading or failed.
- Never `.then()`, never `useEffect` + fetch. Polling is `refetchInterval`.

## Mutations

- One `useMutationTanstack` per action. Multi-step work is a use case, not a call inside `onSuccess`.
- `showLoading()` in `onMutate` and `hideLoading()` in `onSettled`, which runs on success and on error. Never a toggle.
- Disable the submit control with `isPending`. No automatic retry on mutations.
- In `onSuccess`, handle every `kind` of a use case result, then invalidate the affected keys.
- No optimistic updates for stock, prices, roles, devices or outlet status: show what the server confirmed.
- Destructive or access-changing actions (revoke device, deactivate outlet, change role) need a confirm step.

## Errors

- `toErrorKey(error)` maps `AppError.code` to a translation key and falls back to `UNKNOWN_ERROR`. Never show
  `error.message`.
- Query failure → inline error with retry. Mutation failure → `openPopupError()`. `fieldErrors` → `form.setError`
  with our own translation key for that field; the API's field messages are English text and are never shown.
- `403` and `404` can mean access changed: refetch `/v1/staff/me/access` after `forbidden`, and show `not_found` as "not
  available to you".
- `UNAUTHENTICATED` is handled once, by one handler passed as `onError` to both the `QueryCache` and the `MutationCache`
  of the QueryClient (it has no `onError` of its own): clear the query cache and go to `/login`.
  Do not repeat it per controller.
- Sign-out also clears the query cache, so the next user on a shared computer never sees the previous user's data.

## Forms

- The Zod schema checks shape and format; its messages are translation keys. Business rules stay in the domain.
- `useWatch`, never `watch()`.

## Dates and money

- Show the API's `business_date` on orders and shifts; never recompute it.
- "Today" for a date filter follows the **outlet's** `timezone` and `business_day_cutoff`, both from
  `/v1/staff/me/outlets`: with a 04:00 cutoff, 02:00 still belongs to the previous day. Outlets can differ, and the
  browser's timezone is never used.
- OTP countdowns: the API sends durations in seconds (`expires_in`, `resend_after`, or `retry_after` on a `429`), not a
  deadline. Count from when the response arrived, by elapsed time rather than by counting ticks.

## Testing

- `presentation/controllers/__tests__/{page}.controller.test.ts`, with `renderHook(() => Controller(fakeDeps))`.
- Test the returned interface: loading, error, empty, ready, navigation targets, every use case `kind`, loading hidden
  after success and after error, and that a changed outlet changes the query key. Coverage 85%.

## Before marking done

- [ ] No framework hook imported directly; nothing from `@/data` or `@/di`
- [ ] Every query key contains all its inputs
- [ ] `hideLoading()` is in `onSettled`
- [ ] No business rule or helper function in the body
- [ ] The screen needs nothing beyond the returned interface
