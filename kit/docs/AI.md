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
- "Our docs folder is empty. Write a first draft." (skill `backfill-docs`)
- "Which branch do I use for a production bug?"
- "Create the design system from the app code." (skill `design-system`)
- "Add a filter panel to the orders page." The AI adds mockups to the plan (skill `build-ui`).

## Where the AI rules are
- `AGENTS.md`: the rules the AI reads at the start of every task.
- `docs/WORKFLOW.md`: this project's branches, tests, and steps.
- `.agents/skills/`: step-by-step procedures, one folder each.
