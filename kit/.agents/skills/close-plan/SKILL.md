---
name: close-plan
description: Use when the developer says the work is done, finished, or cancelled ("done", "selesai", "sudah beres", "cancel this"). Covers checking the docs, writing the Result, moving the plan to docs/plans/archive/, and removing the AI worktree after the developer confirms.
---

# Close the plan

Project additions: if `.agents/custom/close-plan.md` exists, read it before you start.
Its steps add to this skill. If it and this skill disagree, the custom file wins.

Do this only after the developer says the work is done or cancelled.
Your own opinion that the work is done is not enough.

## 1. Find the plan
Run `./scripts/docs-kit/plan.sh list`. Use the active plan for this branch or task.
A parent plan closes only after all its children: close the child, not the parent,
when one part of a big task is done.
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
- What the change does now, in two or three sentences.
- What differs from the plan, and why.
- Follow-up tasks, if any.
For "cancelled": why the work stopped, and what is already on the branch.
For a hotfix (the MR goes to the production branch): add the follow-up
"bring this fix to <development branch> after the merge". `plan.sh close` refuses a
plan whose hotfix is already in production but not yet in development. If the
developer says "later", close with `--dev-later "<reason>"`.

## 4. Commit everything. Archive the plan.
Work in the folder of the branch (your AI worktree, or the developer's folder if
you worked there). Use `git -C <folder> ...` and `cd <folder> && ./scripts/...`.
1. Run `git -C <folder> status`. Commit every change of this task (code, tests,
   docs): `git -C <folder> add -A && git -C <folder> commit -m "<message>"`.
   Ask the developer about a file you are not sure belongs to the task.
2. Run `cd <folder> && ./scripts/docs-kit/plan.sh close <plan file> done` (or `cancelled`).
   It refuses while other changes are not committed. It sets the status and the
   close time, and moves the plan to `docs/plans/archive/`.
3. Commit the closed plan: `plan: close <task> <short name>` (commit format in `.workflow.conf`).
4. Run `cd <folder> && ./scripts/docs-kit/check-plans.sh`.

## 5. Push and tell the developer
1. Check that nothing is left:
   - `git -C <folder> status` shows no changes.
   - `git -C <folder> log --oneline origin/<start branch>..HEAD` shows the code commits,
     not only the plan commits.
2. Push from that folder: `git -C <folder> push -u origin <branch>`.
   The push check (`scripts/docs-kit/check-push.sh`) stops a push while the branch has
   uncommitted changes in any worktree.
3. Open the MR if `docs/WORKFLOW.md` says so.
4. Give the developer the archived file path, the Result, and the commits on the branch.

## 6. Remove the AI worktree (only after the developer says yes)
Skip this if you worked in the developer's own folder.
1. Run `./scripts/docs-kit/worktree.sh list`. Find your `ai-` worktree for this task.
2. Ask the developer: "Remove the AI worktree `<folder>`? The branch `<branch>` stays."
   Say if the branch is not pushed yet.
3. Only after a clear yes, run `./scripts/docs-kit/worktree.sh remove <folder>`.
   It refuses while the folder has uncommitted changes or an active plan. Do not
   add `--force` unless the developer asks for it.
4. Tell the developer to close any session that still runs in that folder.
