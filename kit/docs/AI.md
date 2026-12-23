# Working with the AI on this project

This page is for developers. "MR" means a merge request on GitLab or a pull request on GitHub. It shows what the AI can do here and how a
task goes. Any AI tool that reads `AGENTS.md` works the same way.

## See what the AI can do
- Ask the AI: "What can you do here?" It lists the tasks, with example
  requests for this project, and the rules it follows.
- Or run `./scripts/docs-kit/ai-skills.sh` yourself.

## Where the AI works
After you approve a plan, the AI works in its own folder (a git worktree),
next to the project: `../<project>-worktrees/ai-<task>-<name>`.
You can keep working in your folder at the same time.

To keep the worktrees inside the project, set `WORKTREE_ROOT='.worktrees'` in `.workflow.conf`.
`worktree.sh` then adds `/.worktrees/` to `.git/info/exclude`, so `git add -A` does not add them.
Also exclude `.worktrees` from tools that scan the whole folder: `tsconfig.json`, ESLint, Jest,
and Tailwind. If you do not, they see a second copy of the code.

- See every worktree, who owns it, and what it does: `./scripts/docs-kit/worktree.sh list`.
  Plain git shows it too: `git worktree list -v` shows "locked: AI: <task> <title>".
- Want the AI in your own folder instead? Say "work in my folder".
- Your own extra folder: `./scripts/docs-kit/worktree.sh new --owner dev ...` (prefix `dev-`).
- When the work is done, the AI asks before it removes its folder. The branch stays.

## How a task goes
It is a conversation, not one order and one answer.

| Step | The AI | You |
|---|---|---|
| 1. Ask | Reads the code and docs. Changes nothing. | Give the task, a task ID, and the expected result. |
| 2. Clarify | Asks up to 3 questions if the task is not clear. Each question has a suggested answer. | Answer, or reply "use your suggestions". |
| 3. Plan | Sends a plan in the chat: goal, branch, files, tests, docs. After approval it saves the plan in `docs/plans/`. If there is a real choice, it shows 2 or 3 options and recommends one. | Approve, change, or reject the plan. |
| 4. Build | Creates its `ai-` worktree, writes the code, the tests, and the docs there. Changes only what the plan says. | Keep working in your own folder. |
| 5. Check | Runs the checks. Fixes the failures. | — |
| 6. Report | Lists what changed and what differs from the plan. | Say "done" when the work is finished. |
| 7. Close | Writes the Result in the plan, moves it to `docs/plans/archive/`, pushes. | Review the MR. The plan is in it. |
| 8. Clean up | Asks: "Remove the AI worktree?" | Say yes. The folder goes, the branch stays. |

## How to answer a plan
| You want | Type |
|---|---|
| Approve | "go", "ok", "approved", "lanjut" |
| Change it | What to change, for example "Use option B" or "Don't touch the API". The AI sends a new plan. |
| Ask about it | Your question. A question is not approval: the AI answers and waits. |
| Stop | "stop" or "cancel" |
| Skip the plan this time | "No plan needed, just do it" (for small, safe changes) |
| Keep the plan for later | "Save the plan". The AI writes a draft in `docs/plans/`. |
| Continue tomorrow | "Continue the plan for CU-86abc123". The AI reads it from `docs/plans/`. |
| Finish | "Done" or "selesai". The AI checks the docs and archives the plan. |

## Example requests
- "Add a `notes` field to the order API. Task CU-86abc123."
- "Fix: the daily report shows yesterday's sales after 17:00. Bug CU-86abc999."
- "Our docs folder is empty. Write a first draft." (skill `backfill-docs`, call it by name:
  `/backfill-docs` in Claude Code)
- "Which branch do I use for a production bug?"
- "Audit the UI." (skill `design-audit`, call it by name: `/design-audit` in Claude Code).
  A report from screenshots, judged against `docs/ui/rubric.md`. No code changes.
- "Help me design the UI. I am not a designer." (skill `design-taste`). It asks about
  your users, shows options with a recommendation, and you pick. The same skill does
  "Define our design principles." and "Plan a revamp of the UI."
- "Create the design system from the app code." (skill `design-system`)
- "Tidy the docs." (skill `tidy-docs`, call it by name: `/tidy-docs` in Claude Code)
- "Add a filter panel to the orders page." The AI adds mockups to the plan (skill `build-ui`).

## Keep the docs small
Every doc the AI reads costs tokens. A doc over 8 KB (`DOC_MAX_KB`) gives a warning in
`check-docs.sh`. The AI proposes a split in the plan, and never splits without your approval.
- See the size and health of the docs: `./scripts/docs-kit/audit-docs.sh`. It changes nothing.
- Let the AI clean up: "tidy the docs" (`/tidy-docs`). It sends a plan first.
- The writing check reports only the lines you changed. Old text does not block a small
  edit. See every alert with `./scripts/docs-kit/check-writing.sh --all`.

Some skills run only when you call them by name: `backfill-docs`, `tidy-docs`, `upgrade-docs-kit`, `design-audit`. They are
big jobs, so the AI does not start them by itself. In tools without that setting, the AI
starts them only when you ask.

## Hotfixes and features at the same time
A hotfix in the production branch must reach the development branch, and features
there must adjust to it. `./scripts/docs-kit/check-hotfix.sh` shows what is missing:
- On the development branch: the hotfix commits to merge in.
- On a feature branch: the hotfixes that change the same files as the feature.
It runs before every push and in CI, as a warning. The AI runs it before it plans a
feature, and puts "bring to development" in every hotfix plan. The branches come from
`PROD_BRANCH` and `DEV_BRANCH` in `.workflow.conf`. Empty means the first that exists:
`main`, `master` and `dev`, `development`, `staging`, `stg`.

## Impact and tests
- Every plan has an "Impact" part. It names what the change touches outside its own
  code: modules, tables, events, env vars, flags, tokens, shared components. It says
  who uses them, and which tests to run again. It is a summary with counts, and the
  command for the full list.
  A wide impact means child plans, or a change in steps.
- Tests protect the behavior that must not change. The AI changes a test only for a
  behavior that the plan changes on purpose, and writes why under "Test changes".
  A test that fails for other behavior means the code is wrong.
- `check-tests.sh` shows each change to an existing test before a push and in CI, and
  marks the ones that the plan does not explain.

## Big and long work
- A big task (many screens, services, or files) becomes a parent plan with child plans.
  Each child is one MR and fits in one session. `plan.sh list` shows the tree.
- The AI writes the state of the work in the plan's "Progress" after each step. A tool
  can summarize a long chat and lose details. The plan and git keep them.
- To continue: "continue <plan file>". The AI checks that the plan, git, and your request
  agree. If they do not, it shows all three and asks you.
- The AI cannot feel when its context is too full. It watches for signs, saves the
  state, and suggests a new session.

## Security
`docs/threat-model.md` says who can send input, what to protect, and the rules that must
hold where input enters. The AI reads the parts that a change touches. No file yet? Ask:
"draft the threat model". An owner then checks the draft.
- Every plan has a "Security" part with a risk: normal or high. For high risk (login,
  permissions, payments, personal data, uploads, outside input), the AI runs the
  `security-review` skill before the MR. It reviews the diff and changes no code.
- `check-secrets.sh` warns about keys and passwords in new lines, before every push and in CI.
- `check-deps.sh` checks the dependencies for known vulnerabilities.
- Optional: Cloudflare's security-audit skill (`install.sh --with-security-audit`) for
  full audits. Its authors advise a full audit of code you do not trust from outside
  the repository, in a container.

## Upgrade docs-kit
Ask: "upgrade docs-kit to v<version>" (`/upgrade-docs-kit`). The AI runs a dry run first.
Its plan shows what is new and which files change. It also lists the parts of the setup
that the project misses, also from older versions. It upgrades after your approval.
Check the setup at any time: `./scripts/docs-kit/doctor.sh`. It changes nothing.

## Change how a skill works in this project
Do not edit a kit skill: an upgrade stops on it. Write the addition in
`.agents/custom/<skill>.md`, for example `.agents/custom/new-feature.md`.
The skill reads it before it starts, and the file wins on a conflict.
See `.agents/custom/README.md`.

## Where the AI rules are
- `AGENTS.md`: the rules the AI reads at the start of every task.
- `docs/WORKFLOW.md`: this project's branches, tests, and steps.
- `.agents/skills/`: step-by-step procedures, one folder each.
- `.agents/custom/`: this project's additions to the kit skills.
