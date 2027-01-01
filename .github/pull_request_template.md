<!--
PR title = the commit on main (squash merge), so use the commit format, without ticket ids:
  feat(login): add otp code step
The scope is the feature; it is optional for chore, ci, docs, style and revert.
-->

## What

<!-- What changed and why, in a few lines. -->

**Spec:** <!-- `.claude/specs/<name>.md`, or "none" for work without a feature spec -->

## API

<!-- Delete this section if no endpoint is involved. -->

| Endpoint | Built or mocked |
| -------- | --------------- |
|          |                 |

<!-- Link any change made in madkunyah-docs, including new proposals in planned/. -->

## Screens

| Phone | Desktop |
| ----- | ------- |
|       |         |

<!--
Screenshots or a short recording of every state you touched: loading, error, empty, ready.
This repository is public: use invented data, never real staff, customers or sales figures.
Delete this section for non-UI changes.
-->

## How to test

<!-- Include the role and outlet access needed, and whether NEXT_PUBLIC_MOCK_PLANNED_API must be on. -->

1.

## Checklist

CI covers formatting, types, lint, layer boundaries, tests, coverage and the build. Check what it cannot, and delete
lines that do not apply.

- [ ] `/verify` reports ready, including the rule checklists for each layer touched
- [ ] Matches the Figma frames for every state, or the differences are listed above
- [ ] Checked at phone and desktop width, with the keyboard, in Indonesian and English
- [ ] Hidden or unavailable without the permission, and while access is loading or failed
- [ ] Changing the outlet changes the data shown
- [ ] Every API error code shows a translated message, never the raw one
- [ ] Mocked screens show the "sample data" label
- [ ] No secrets, tokens, OTP codes, phone numbers, email addresses or `console.log`
