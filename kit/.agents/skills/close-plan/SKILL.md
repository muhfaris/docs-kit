---
name: close-plan
description: Use when the developer says the work is done, finished, or cancelled ("done", "selesai", "sudah beres", "cancel this"). Covers checking the docs, writing the Result, moving the plan to docs/plans/archive/, and removing the AI worktree after the developer confirms.
---

# Close the plan

Do this only after the developer says the work is done or cancelled.
Your own opinion that the work is done is not enough.

## 1. Find the plan
Run `./scripts/plan.sh list`. Use the active plan for this branch or task.
If there is more than one, ask the developer which one.

## 2. Check the work (for "done")
1. Run the check command in `AGENTS.md`. Fix every failure first.
2. Compare the plan with the change on this branch. Every item in "Code",
   "Tests", and "Docs" is done, or is in "Changes from the plan" with a reason.
3. Make sure the docs describe the result. Use the "Keeping docs current"
   table in `AGENTS.md`. The plan does not replace those docs.

If something is missing, tell the developer. Do not close the plan.

## 3. Write the Result
Fill the "## Result" section, in the style of `docs/WRITING.md`:
- What was built, in two or three sentences.
- What differs from the plan, and why.
- Follow-up tasks, if any.
For "cancelled": why the work stopped, and what is already on the branch.

## 4. Archive
1. Run `./scripts/plan.sh close <plan file> done` (or `cancelled`).
   It sets the status and the close time, and moves the file to `docs/plans/archive/`.
2. Commit: `plan: close <task> <short name>` (follow the commit format in `.workflow.conf`).
3. Run `./scripts/check-plans.sh`.

## 5. Push and tell the developer
1. Push the branch, and open the MR if `docs/WORKFLOW.md` says so.
2. Give the developer the archived file path and the Result.

## 6. Remove the AI worktree (only after the developer says yes)
Skip this if you worked in the developer's own folder.
1. Run `./scripts/worktree.sh list`. Find your `ai-` worktree for this task.
2. Ask the developer: "Remove the AI worktree `<folder>`? The branch `<branch>` stays."
   Say if the branch is not pushed yet.
3. Only after a clear yes, run `./scripts/worktree.sh remove <folder>`.
   It refuses while there are uncommitted changes or an active plan. Do not
   add `--force` unless the developer asks for it.
4. Tell the developer to close any session that still runs in that folder.
