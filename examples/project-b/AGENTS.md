# Project B

Daily sales reports for the finance team. Go 1.24, PostgreSQL.

## Commands
- Check everything: `make check` ← ALWAYS run this before you say you're done,
  and fix every failure. Docker must run (tests use containers).
- Branch check: `./scripts/docs-kit/check-workflow.sh` (add `TARGET=<branch>` before an MR)

## Before any code change (always, also for small fixes)
1. Read `docs/WORKFLOW.md`. It says which branch to start from, how to write
   tests here, and what to do after the merge.
2. Send the developer a plan: the goal, the branch, each file you will change,
   the tests, and the docs. Then STOP and wait for approval.
   - Before approval, work read-only. Do not create, edit, or delete files.
     Exception: if the developer says "save the plan", save it as a draft with
     `./scripts/docs-kit/plan.sh new ... --status draft`. UI mockups in the plan folder
     are part of the plan (skill `build-ui`).
   - Approval is a clear yes from the developer ("go", "ok", "lanjut").
     A question or a comment is not approval. Your own message is never approval.
   - Approval covers only the plan. To change a file that is not in the plan, ask again.
   - Skip the plan only if the developer says so for this task.
   - After approval, work in your own AI worktree, not in the developer's folder:
     `./scripts/docs-kit/worktree.sh new --plan <plan file> ...`. The plan is its first commit.
     Close the plan when the developer says the work is done. See `docs/plans/README.md`.
     Remove the worktree only after the developer says yes.
   - In a worktree, run git as `git -C <worktree path> ...`. Commit your work there
     as you go. Never push a branch with uncommitted changes.
   - At the start of a task, run `./scripts/docs-kit/plan.sh list`. Continue an existing plan.
3. Do not write code on a branch until `./scripts/docs-kit/check-workflow.sh` passes.
4. If your case is not in `docs/WORKFLOW.md`, ask the developer. Do not guess.
- All work starts from `staging` and has its MR to `staging`. Never open an MR to `main`.
- Tests that touch the database use a real PostgreSQL in a container:
  `db := testutil.NewPostgres(t)`. Do not use sqlmock, testify/mock, or gomock.
  `.golangci.yml` fails the build if a test imports them.

## Talking with the developer
- If the task is not clear, ask up to 3 questions, each with your suggested answer. Then plan.
- If there is a real choice, show 2 or 3 options in the plan and recommend one.
- If the developer asks what you can do, or has no task yet, use the `what-can-you-do` skill.
- The guide for developers is `docs/AI.md`.

## Rules (whole project)
- All database access goes through `internal/repository`.
- Do not change a report column name. Dashboards read the column names.

## Where to find more (open only when the task needs it)
- Where each kind of doc goes + templates → `docs/README.md`
- How to write docs → `docs/WRITING.md`. Follow it for every doc you write.
- Business rules and why → `docs/domain.md`
- `docs/plans/archive/` is history: what the team planned then. Do not use it as
  the source of truth. The code and the other docs are the truth.
- UI: design system, mockups, side-by-side comparison → `docs/ui/README.md`
- This project's own docs folders (content that fits no kit folder) → `docs/MAP.md`
- Known traps → `docs/pitfalls.md`
- Step-by-step procedures → `.agents/skills/`

## Keeping docs current
| If you change… | Also update… |
|---|---|
| a business rule | `docs/domain.md` (rule + why) |
| how the team works (branches, MR targets, test style) | `docs/WORKFLOW.md` AND `.workflow.conf`, in the same change. They must agree. |

Never invent a business reason. If you don't know the why, ask the developer.
