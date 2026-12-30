# <Feature>

- **Status:** Draft | Approved | In progress | Done (mocked) | Done
- **Route:** `/…`
- **Branch:** `feat/…`

## Goal

Who uses this and what they can do afterwards, in two or three sentences.

**Not included:** …

## Screens

For each screen: what it shows, in order of importance, and the actions on it.

| State | What the user sees |
| --- | --- |
| Loading | |
| Empty | Why it is empty, and what to do |
| Error | |
| Ready | |

**Search params:** name, allowed values, default.

## Figma

Link exact frames (the URL contains `node-id=`). Write "not designed" for a missing state and settle it under "Decisions".

| Screen or state | Phone | Desktop |
| --- | --- | --- |
| | | |

## Access

| What | Needs |
| --- | --- |
| See the screen | |
| <action> | |

## API

| Endpoint | Status | Used for | Source |
| --- | --- | --- | --- |
| `GET /v1/…` | built / planned | | file and type |

**Error codes with their own behaviour:** `code` → what happens. All others use the default handling.

## Technical design

- **Entities and repository methods:**
- **Use cases:** name and the decision each makes, or "none"
- **Query keys and what each mutation invalidates:**

## Text

| Key | `id` | `en` |
| --- | --- | --- |

## Acceptance criteria

- [ ] AC-1 …

## Decisions

Open choices with a recommendation; after approval, what was decided.

## Progress

- [ ] 1 Spec approved
- [ ] 2 Domain
- [ ] 3 Data
- [ ] 4 Shared DI
- [ ] 5 Controller
- [ ] 6 Screen
- [ ] 7 Verified
