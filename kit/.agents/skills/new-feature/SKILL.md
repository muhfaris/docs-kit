---
name: new-feature
description: Use when building a new feature or changing behaviour in this project (not for typo fixes or pure refactors). Covers investigating read-only, a plan the developer approves, then building with docs in the same change.
---

# Build a feature: plan → approval → code + docs

Project additions: if `.agents/custom/new-feature.md` exists, read it before you start.
Its steps add to this skill. If it and this skill disagree, the custom file wins.

Until the developer approves the plan, work read-only: read files, search,
and run commands that change nothing. Do not create, edit, or delete files.
Do not create branches. One exception: when the developer says "save the plan",
write it as a draft plan file (step 3).

## 1. Investigate (read-only)
1. Run `./scripts/docs-kit/plan.sh list`. If a plan for this task exists, continue it:
   first do "Continue a plan" in `docs/plans/README.md` (the plan, git, and the chat agree?).
2. Read `docs/WORKFLOW.md`. If it and this skill disagree, `docs/WORKFLOW.md` wins.
   Find the start branch and the MR target in its "Which branch do I start from?" table.
3. Read `docs/README.md` to know where each kind of doc lives.
4. Read only the docs this feature touches:
   - a PRD for this feature in `docs/product/prd/`? → read it. Put its path and the
     requirement IDs on the plan's `PRD:` line.
   - business rule involved? → `docs/domain.md`
   - a multi-step process (crosses modules, calls an external system, has a delayed
     step or statuses)? → its file in `docs/flows/`, and `docs/integrations/` for the external system
   - exact payloads → `contracts/`
5. If the request conflicts with a documented business rule, ask the developer
   which one is right. Do not pick one yourself.
6. Run `./scripts/docs-kit/check-hotfix.sh --fetch`. It lists hotfixes in the production
   branch that the start branch or this branch does not have yet.
   - Read each one (`git show <commit>`), also its docs. A hotfix can change a rule
     that this feature uses.
   - The development branch misses them? Tell the developer: production must be merged
     into development first. Put it in the plan as the first step.
   - Make the plan follow the hotfix: the same rules, no code that undoes the fix.

How to read code (cheapest first):
1. The docs. Next, `./scripts/docs-kit/code-map.sh --path <folder>` for a map of the area.
2. A code graph or a language server, if your tool has one. Examples: a CodeGraph
   MCP server, an LSP tool. Find callers, callees, and what else uses the code
   you will change. Use it for "Impact" (below).
3. Search and read only the parts you need. For a doc over 8 KB, read its headings
   first (`grep -n '^#' <file>`).

Impact: who uses what you change (before the plan)
1. List what the change touches outside its own code, if anything. Examples:
   - exported functions and their behavior, exported names.
   - tables or columns, API requests and responses, events or topics.
   - env vars, flags, design tokens, shared components, error codes that clients read. Ask: can other code, data, a system, or a team break or behave
   differently? Local names, comments, formatting, wording inside one screen, and a
   refactor with the same behavior are not Impact. If nothing else depends on the
   change, write "None: internal change" and skip the next steps.
2. Find their users. With a code graph or a language server: find the references.
   Without one: search for the import path of a module, or for the name of a table,
   event, env var, flag, or token (`grep -rn "<name>" <source folders>`).
3. Follow each user up to an entry point: an API route, a page, a job, a consumer,
   a command. Read only the code between them, not every file.
4. Write the "Impact" section of the plan. It is a summary by kind of entry point,
   with counts. Add the command that gives the full list, the behavior that changes
   on purpose, and the tests to run again. Do not list every file.
5. More than about 10 entry points, or a shared part with many users? Say so.
   Propose child plans, or a change in steps: add the new next to the old, move the
   users, and remove the old after that. In a parent plan, "Impact" names only the
   areas; each child plan has the details of its part.
6. Found a link that was hard to find (for example a job that reads the table you
   change)? Propose a line for `docs/pitfalls.md` or `docs/flows/` in the plan's "Docs".
   Do not make a file that maps all the links: it goes stale.

If the feature adds or changes a screen, a page, or a component, also follow the
`build-ui` skill. It adds mockups to the plan, builds with the design system, and compares.

Too big for one plan? Signs: more than one service or area, more than about 3 screens,
more than about 15 files, or more than one session of work. Then propose a parent plan
with child plans ("Big tasks" in `docs/plans/README.md`): the phases, the order (shared
parts first), and what each child delivers. Each child is one MR and one session.

## 2. Clarify (only if needed)
If the request does not say the goal, the expected result, or the scope, ask
before you plan.
- Ask at most 3 questions, in one message.
- Give your suggested answer for each question, so the developer can reply "ok".
- Do not ask what the code or the docs already answer.

## 3. Send the plan. STOP.
Send the developer a plan with these parts:
- **Goal**: the feature in one or two sentences, in your own words.
- **Branch**: start branch, new branch name, MR target (from `docs/WORKFLOW.md`).
- **Code**: each file you will change or create, and what changes in it.
- **Impact**: the summary from "Impact" in step 1.
- **Tests**: the tests you will write, in the style of the "Tests" section in `docs/WORKFLOW.md`.
  Expected values come from the PRD, a contract, or the plan. Existing tests that will
  change, with the reason ("Test changes").
- **Security**: the risk (normal or high), the surfaces of `docs/threat-model.md` that
  the change touches, sensitive data, new input or routes, and the access check.
  High: login, permissions, payments, personal data, uploads, outside input, secrets.
- **Docs**: each doc you will change, from the "Keeping docs current" table in
  `AGENTS.md`. If no doc changes, say why.
- **Questions**: anything you are not sure about.
- **Options**: only if there is a real choice (two designs, two libraries).
  Show 2 or 3 options, one line each with the trade-off, and the one you recommend.

Then STOP. Wait for the developer's answer.
- A clear yes ("go", "ok", "approved", "lanjut") is approval.
- A question or a comment is not approval. Answer it, update the plan, and wait again.
- "Use option B" or another change: send the new plan and wait again.
- Your own message is never approval.

If the developer says "save the plan", or the talk will go on later:
run `./scripts/docs-kit/plan.sh new --task <task ID> --title "<short name>" --status draft`
and write the plan in that file. Fill every section you know.

## 4. Start your own worktree (after approval)
Work in a separate folder (an AI worktree), not in the developer's folder.
Then the developer can keep working at the same time.
If the developer says "work in my folder", use the old way. Create the branch
from `origin/<start branch>` in this folder, and skip steps 2 and 3.

1. Save the approved plan in this folder. New plan:
   `./scripts/docs-kit/plan.sh new --task <task ID> --title "<short name>"`.
   Draft that exists: use that file. Fill every section with the approved plan.
2. Run `./scripts/docs-kit/worktree.sh new --plan <plan file> --start <start branch> --branch <new branch>`.
   Add `--message "<commit message>"` if `.workflow.conf` has a COMMIT_PATTERN.
   It creates `<root>/ai-<task>-<name>`, moves the plan there, commits it as the
   first commit, and locks the folder with the reason "AI: <task> <title>".
3. Tell the developer the folder path. From now on, read, change, and run
   everything in that folder only. If your tool cannot work there, ask the
   developer to open a new session in <path> and to say "continue <task>" in it.
   Some tools go back to the first folder after each command. So:
   - Run git as `git -C <worktree path> ...`.
   - Run scripts as `cd <worktree path> && ./scripts/...`, in one command.
   - Never run `git add`, `git commit`, or `git push` for this task in the developer's folder.
4. Run `./scripts/docs-kit/check-workflow.sh` in the worktree. If it fails, fix the branch now.
   You cannot repair a branch from the wrong start branch later.
5. Do the other "Before you start a feature" steps in `docs/WORKFLOW.md`.

## 5. Build (only what the plan says)
- Run `./scripts/docs-kit/plan.sh status <plan file> in-progress`.
- Checkpoint: after each step, update "Progress" in the plan (done, next, decisions and
  why, rejected options and why, open questions, files touched). Watch for the signs in
  `docs/plans/README.md` ("Checkpoint"). On a sign, checkpoint and suggest a new session.
- Commit in the worktree after each step that works (tests pass), not only at the end:
  `git -C <worktree path> add -A && git -C <worktree path> commit -m "<message>"`.
  Follow the commit format in `.workflow.conf`. Read `git -C <worktree path> status`
  before each commit, so you commit only files of this task.
- Follow the root and folder `AGENTS.md` rules, and any other skill in
  `.agents/skills/` that matches part of the work.
- If you must change a file that is not in the plan, or change the approach,
  STOP. Tell the developer what changed and why. Wait for approval again.
  After approval, add a line to "Changes from the plan" in the plan file.

## 6. Update docs in the same change
Write every doc change in the style of `docs/WRITING.md`.
- Edit the existing doc. Do not create a second doc about the same thing.
- Content that fits no folder in `docs/README.md` or `docs/MAP.md`: propose a new
  folder (see "Add a folder" in `docs/MAP.md`). Do not create it without approval.
- The feature changes what its PRD says (scope, a requirement)? Tell the developer.
  Change the PRD in `docs/product/prd/` only after approval.
- New external system or new flow → copy the template from `docs/_templates/`.
- Changed an event or API shape → update `contracts/` first. Change the code after that.
- New business rule → add a row to `docs/domain.md` with the **why**.
  If the developer did not tell you the why, ask. Do not invent one.
- New trap you discovered → add it to `docs/pitfalls.md`.
- New code area that will always need a doc → add a line to `.docs-map`.

## 7. Check
Run the "check everything" command from the root `AGENTS.md`. Fix every failure.
Also run the tests that "Impact" lists for the users of what you changed.

Tests protect the behavior that must not change:
- A behavior that changes on purpose (the plan's "Impact" or the PRD says so): change,
  replace, or delete its tests. Write each one in "Test changes" in the plan, with the
  reason.
- A test that fails for behavior that must not change: the code is wrong. Fix the code.
- Never make a test weaker to pass it: no looser assertion, no skip, no mock of the
  code under test, no `.only`.
- Not sure which case it is? STOP and ask the developer. Show the test, the old and
  new result, and the reason you think the test is wrong.

`./scripts/docs-kit/check-tests.sh` lists the test changes of the branch and matches
them with "Test changes" in the plan. Explain or undo each one it marks.

Security, before you ask if the work is done:
- Risk high in the plan: use the `security-review` skill. Fix its findings in this change
  after the developer approves them.
- Risk normal: check your diff against the invariants of the surfaces you touched.
- A dependency added or updated: run `./scripts/docs-kit/check-deps.sh`.
- `./scripts/docs-kit/check-secrets.sh` runs before every push. Move each secret to the
  environment. Tell the developer to rotate a secret that a push sent out.

Ask the developer if the work is done. When they say yes, use the `close-plan` skill.
Close the plan before the MR goes to its target. `scripts/docs-kit/check-plans.sh` fails otherwise.
Do the "Before you open the MR" steps in `docs/WORKFLOW.md`.
Run `TARGET=<MR target> ./scripts/docs-kit/check-workflow.sh` before you open the MR.

Before the push, `check-hotfix.sh` runs again (git hook and CI). Does a hotfix change
files of this feature? Update the branch from the development branch. Adjust the
feature, and add the change to "Changes from the plan".

## 8. After the merge
Do the "After the MR is merged" steps in `docs/WORKFLOW.md`, if it has them
(for example: cherry-pick to another branch).

## 9. Summarise
List: code changed, docs changed, anything that differs from the approved plan,
and any doc you were unsure about.
