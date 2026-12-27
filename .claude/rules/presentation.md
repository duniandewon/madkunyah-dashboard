---
paths:
  - "app/**"
  - "presentation/screens/**"
  - "presentation/components/**"
  - "presentation/contexts/**"
  - "presentation/constants/**"
  - "presentation/i18n/**"
  - "presentation/utils/**"
  - "presentation/hooks.types.ts"
  - "components/**"
---

# Routes, screens and components

The thinnest layer: props in, JSX out. Logic lives in the controller (see the controller rule).

## Route files (`app/**/page.tsx`)

```tsx
// app/orders/detail/page.tsx
import { Suspense } from 'react';
import OrderDetailScreen from '@/presentation/screens/order-detail';
import OrderDetailSkeleton from '@/presentation/screens/order-detail/components/order-detail-skeleton';

export const metadata = { title: 'Order · MadKunyah' };

export default function Page() {
  return (
    <Suspense fallback={<OrderDetailSkeleton />}>
      <OrderDetailScreen />
    </Suspense>
  );
}
```

- Server components: `metadata` and the screen, nothing else. No fetching, logic or hooks.
- Wrap the screen in `<Suspense>` if anything in it reads search params; the static build fails without it.
- Ids are search params (`/orders/detail?outletId=…&orderId=…`). A missing or malformed id shows a not-found state, not a
  crash.
- The route table is in `CLAUDE.md`; paths live in `presentation/constants/routes.ts`. Never hard-code one.
- Each route segment has an `error.tsx`: a client component that recovers with `retry`.
- There is no server to redirect: the session check and permission gate are client components. While they load, show a
  skeleton, never the protected screen.

## Page shells (`presentation/screens/{page}/index.tsx`)

```tsx
'use client';

import { container } from '@/di/controllers/overview';
import type { OverviewControllerInterface } from '@/presentation/controllers/overview.controller';
import SalesSummary from './components/sales-summary';
import styles from './overview.module.css';

export default function OverviewScreen() {
  const c = container.resolve<OverviewControllerInterface>('overviewController');

  return (
    <main className={styles.main}>
      <SalesSummary status={c.status} errorText={c.errorText} netSales={c.netSales} onRetry={c.onRetry} />
    </main>
  );
}
```

- The only component that calls `container.resolve`: once, first line, unconditionally. No hooks or logic of its own.

## Sections (`presentation/screens/{page}/components/{section}/index.tsx`)

- All data, callbacks and `t` arrive as props. No `useTranslation()`, no `container.resolve()`, no `@/domain` or `@/data`
  imports; take types from the controller file.
- Pass only the props a section uses, not the whole controller.
- Local state only for visuals (accordion, tooltip). Anything that affects data belongs to the controller.
- Used by two screens → move it to `presentation/components/`.
- Plain functions, `export default`, typed props. No `React.FC`, no `forwardRef` (in React 19 `ref` is a prop).
- Semantic HTML: `button` for actions, `form` with labels, `table` with `th scope` for tabular data.

## Contexts (`presentation/contexts/`)

- Only for app-wide UI state, never server data. Their hooks are registered in DI.
- The loading provider counts: `showLoading` adds, `hideLoading` subtracts, floor at zero, so overlapping mutations do
  not hide each other's overlay.

## Dashboard screens

- Every data section renders four states: loading (skeleton), error with retry, empty with a reason, ready.
- Show the outlet and period next to the figures they describe.
- Numbers are right-aligned with `tabular-nums`; money arrives formatted from the controller.
- Tables scroll inside their own container; the page never scrolls sideways.
- Void, discount and variance are never signalled by colour alone: word or sign plus style.
- Hide what the staff member may not use. Disable only for a temporary reason, and state the reason.

## Styling (Tailwind 4 + CSS Modules)

- shadcn/ui files in `components/ui/` keep their generated Tailwind classes; the rules below are for our own components.
- Every component that has styles has a co-located `.module.css`. Its first line is
  `@reference "<relative path>/app/globals.css";`.
- camelCase class names with `@apply` and theme tokens from `globals.css`; no raw hex values. Raw CSS only where Tailwind
  has no utility.
- No Tailwind class strings in JSX. No inline `style` except CSS variables for dynamic values:
  `style={{ '--progress': '40%' } as React.CSSProperties}`.
- Mobile first: base styles for a phone, then `@variant md` / `lg`.
- Interactive elements define hover, `:focus-visible`, disabled and pressed states.

## Text, images, accessibility

- No literal user-facing text in JSX: every string is a key in both `id` and `en`.
- Images live in `public/` with `width`, `height` and `alt`; `next/image` works only unoptimized in a static export.
- `role="alert"` for field errors, `aria-live="polite"` for updated results. Dialogs trap focus and return it on close.
- Touch targets at least 44px; respect `prefers-reduced-motion`.

## Testing

- `__tests__/index.test.tsx` for shells and sections. Query by role and text, `userEvent` for interaction, `t` as
  `(k) => k`. Shells: mock `container.resolve` and assert the props reach the sections.

## Before marking done

- [ ] No logic in route files, no hooks in shells, no DI in sections
- [ ] Loading, error, empty and ready states all render
- [ ] No hard-coded text, route or colour
- [ ] Works with the keyboard and at phone width
