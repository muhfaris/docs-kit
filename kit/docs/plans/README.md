# Plans

One file for each feature or bug fix, so a plan is not lost when a chat ends.

## Names
`<UTC yyyymmdd-hhmm>-<task>-<short-name>.md`, for example
`20261218-1645-CU-86abc123-volume-discount.md`.
The time comes first, so the files sort by date.
Create every plan with `./scripts/docs-kit/plan.sh new`, so every name has this form.

## Life of a plan
| Status | When | Where |
|---|---|---|
| `draft` | The developer says "save the plan" before approval | `docs/plans/` |
| `approved` | The developer approves. It is the first commit on the branch. | `docs/plans/` |
| `in-progress` | During the build. Changes go in "Changes from the plan". | `docs/plans/` |
| `done` or `cancelled` | The developer confirms the work is finished, or stops it | `docs/plans/archive/` |

Close the plan in the same MR, before the merge.
`scripts/docs-kit/check-plans.sh` fails an MR to a long-lived branch while a plan is active.
So `main` and `staging` only contain archived plans.

## Commands
- `./scripts/docs-kit/plan.sh list`: the active plans
- `./scripts/docs-kit/plan.sh new --task CU-1 --title "Name" [--status draft]`
- `./scripts/docs-kit/plan.sh status <file> approved|in-progress`
- `./scripts/docs-kit/plan.sh close <file> done|cancelled`

## Archived plans are history
A plan in `archive/` tells what the team planned at that time.
It is not the current truth. The code and the other docs in `docs/` are.
