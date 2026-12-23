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

## Big tasks: a parent plan and child plans
A task that does not fit in one session or one MR gets a parent plan and child plans.
Signs:
- more than one service or area
- more than about 3 screens, or more than about 15 files
- an "Impact" with more than about 10 entry points
- a revamp
- The parent plan (`plan.sh new --kind parent`) has the goal, the phases, the order,
  and a "Children" list. Its "Impact" names only the areas and the child plan for each.
  Each child plan has the detailed "Impact" of its own part. Shared parts come first (tokens, shared components, a shared API).
- Each child (`plan.sh new --parent <parent file>`) is one MR, and fits in one session.
  For a UI revamp, the parent is `docs/ui/revamp.md`:
  `plan.sh new --parent docs/ui/revamp.md --screen "<screen>"`. The screen's row in
  `revamp.md` then follows the child: first `in-progress`, and `new` when it closes as done.
- `plan.sh list` shows each parent with its children and how many are closed.
- A parent closes after all its children. It can stay active on `main` and `staging`
  while its children merge one by one (`check-plans.sh` allows it).
- The parent file does not hold the children's status: `plan.sh list` reads it from
  the children. So children that run at the same time never edit the same file.
  (Revamp screens are rows in `revamp.md`: two children that merge at the same time can
  ask git to merge two table rows. Keep both rows.)

## Checkpoint: the plan holds the state, not the chat
The chat is not a safe place for the state of the work. A long chat gets summarized,
and a summary drops details: small decisions, rejected options, exact paths.
Update the plan's "Progress" section:
- after each step that is done, with its commit
- after each decision, with the reason, and each rejected option, with the reason
- before the session ends
- when one of these signs shows. You cannot feel when your context is too full, so
  watch for signs that you can see:
  - the next step is in another area of the code
  - the tool shows that the context is more than about half full
  - you read the same file again, or you are not sure about an earlier decision
  - you read more than about 20 files for this task

After a checkpoint for one of those signs, suggest a new session to the developer.
Say: "The state is in <plan file>. In a new session, say: continue <plan file>."

To search many files, use a sub-agent if your tool has one. Keep only its answer.

## Continue a plan: check before you work
In a new session, or after a summary:
1. Read the plan: "Goal", the decisions, "Progress", and "Changes from the plan".
2. Read git: `git log --oneline <start branch>..HEAD` and `git status`.
3. Compare the plan with git: a step marked done with no commit, or a commit that no
   step names.
4. Compare the developer's request in the chat with the plan.
5. If any of them disagree, STOP. Do not pick one yourself. Send this, and wait:
```
Not the same: <topic>
- Chat (the request now): <what the developer asks>
- Plan (<file>, section <x>): <what it says>
- Git (<branch>): <what is there: commits, files, state>
Options:
  A. Follow the chat → <what changes: the plan, code already written>
  B. Follow the plan → <what changes>
  I recommend <A/B>, because <reason>.
```
6. Write the answer in "Progress" (decision and reason). A change to the plan also goes
   in "Changes from the plan".

## Commands
- `./scripts/docs-kit/plan.sh list`: the active plans, children under their parent
- `./scripts/docs-kit/plan.sh new --task CU-1 --title "Name" [--status draft]`
- `./scripts/docs-kit/plan.sh new ... --kind parent` / `--parent <file>` / `--parent docs/ui/revamp.md --screen "<screen>"`
- `./scripts/docs-kit/plan.sh status <file> approved|in-progress`
- `./scripts/docs-kit/plan.sh close <file> done|cancelled`

## Archived plans are history
A plan in `archive/` tells what the team planned at that time.
It is not the current truth. The code and the other docs in `docs/` are.
