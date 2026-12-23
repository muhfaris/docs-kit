---
name: fix-bug
description: Use when fixing a bug, an error, or wrong behaviour in this project. Covers investigating read-only, a plan with the root cause that the developer approves, then a failing test, the fix, and the docs.
---

# Fix a bug: cause → plan → approval → fix

Project additions: if `.agents/custom/fix-bug.md` exists, read it before you start.
Its steps add to this skill. If it and this skill disagree, the custom file wins.

Until the developer approves the plan, work read-only: read files, search,
read logs, and run commands that change nothing (existing tests are fine).
Do not create, edit, or delete files. Do not create branches.
One exception: when the developer says "save the plan", write it as a draft
plan file (step 3).

## 1. Investigate (read-only)
1. Run `./scripts/docs-kit/plan.sh list`. If a plan for this bug exists, continue it:
   first do "Continue a plan" in `docs/plans/README.md` (the plan, git, and the chat agree?).
2. Read `docs/WORKFLOW.md`. If it and this skill disagree, `docs/WORKFLOW.md` wins.
3. Find out where the bug is (for example: production, or only staging).
   Use the method in `docs/WORKFLOW.md`. If it gives no method, ask the developer.
   The answer decides the start branch. Find it, and the MR target, in the
   "Which branch do I start from?" table.
4. Find the smallest input that shows the bug.
5. Read the code path from the input to the wrong output.
6. Read `docs/pitfalls.md` and the folder `AGENTS.md`. The "bug" can be
   behaviour that is correct on purpose.

How to read code (cheapest first):
1. The docs. Next, `./scripts/docs-kit/code-map.sh --path <folder>` for a map of the area.
2. A code graph or a language server, if your tool has one. Examples: a CodeGraph
   MCP server, an LSP tool. Find callers, callees, and what else uses the code
   you will change. Use it to trace the code path and the impact of the fix.
3. Search and read only the parts you need. For a doc over 8 KB, read its headings
   first (`grep -n '^#' <file>`).

Impact: only for what others depend on (exported functions and their behavior,
tables, API requests and responses, events, env vars, flags, shared components). A fix
inside one function with the same outside behavior: write "None: internal change".
Otherwise, find the users of each function, table, event, env var, or flag that you change. Use a code graph or a language server,
or search for the import path or the name (`grep -rn "<name>" <source folders>`).
Follow them up to their entry points (API routes, pages, jobs, consumers).
A link that was hard to find: propose a line for `docs/pitfalls.md` in the plan's "Docs".

If you cannot find the cause, stop. Tell the developer what you tried.
If the correct behaviour is not clear, ask the developer. Do not guess.

If the fix adds or changes a screen, a page, or a component, also follow the
`build-ui` skill. It adds mockups to the plan, builds with the design system, and compares.

## 2. Clarify (only if needed)
If you cannot find or reproduce the bug, ask before you plan. Typical gaps:
the steps, the expected result, the real result, the environment, an example ID.
- Ask at most 3 questions, in one message.
- Give your suggested answer or your best guess for each question.
- Do not ask what the code, the logs, or the docs already answer.

## 3. Send the plan. STOP.
Send the developer a plan with these parts:
- **Root cause**: one or two sentences, and the proof (file and line, log, or input).
- **Where**: production or staging only, and how you know.
- **Branch**: start branch, new branch name, MR target (from `docs/WORKFLOW.md`).
  For a hotfix, the MR goes to the production branch. Also say how the fix reaches
  the development branch after the merge (merge or cherry-pick, from `docs/WORKFLOW.md`).
  See the branch names with `./scripts/docs-kit/check-hotfix.sh --branches`.
- **Impact**: who uses the code that the fix changes, as a summary with counts, and the
  tests to run again (the plan's "Impact" section).
- **Test**: the test you will write that fails now and passes after the fix.
  Existing tests that change, with the reason ("Test changes").
- **Fix**: each file you will change, and what changes. Keep it small. No refactoring.
- **Security**: the risk (normal or high), the surfaces of `docs/threat-model.md` that
  the change touches, sensitive data, new input or routes, and the access check.
  High: login, permissions, payments, personal data, uploads, outside input, secrets.
- **Docs**: `docs/pitfalls.md` or another doc, or why no doc changes.
- **Options**: only if there is a real choice (two designs, two libraries).
  Show 2 or 3 options, one line each with the trade-off, and the one you recommend.

Then STOP. Wait for the developer's answer.
- A clear yes ("go", "ok", "approved", "lanjut") is approval.
- A question or a comment is not approval. Answer it, update the plan, and wait again.
- "Use option B" or another change: send the new plan and wait again.
- Your own message is never approval.

If the developer says "save the plan", or the talk will go on later:
run `./scripts/docs-kit/plan.sh new --task <bug ID> --title "<short name>" --status draft`
and write the plan in that file. Fill every section you know.

## 4. Start your own worktree (after approval)
Work in a separate folder (an AI worktree), not in the developer's folder.
Then the developer can keep working at the same time.
If the developer says "work in my folder", use the old way. Create the branch
from `origin/<start branch>` in this folder, and skip steps 2 and 3.

1. Save the approved plan in this folder. New plan:
   `./scripts/docs-kit/plan.sh new --task <bug ID> --title "<short name>"`.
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
5. Do the other "Before you fix a bug" steps in `docs/WORKFLOW.md`.

## 5. Test first. Fix after that (only what the plan says)
1. Run `./scripts/docs-kit/plan.sh status <plan file> in-progress`.
   After each step, update "Progress" in the plan ("Checkpoint" in `docs/plans/README.md`).
2. Write the test from the plan, in the style of the "Tests" section in `docs/WORKFLOW.md`.
3. Run it. Make sure it fails for the reason in the root cause.
4. Make the fix from the plan. Run the test again. It must pass.
   Commit the test and the fix in the worktree:
   `git -C <worktree path> add -A && git -C <worktree path> commit -m "<message>"`
   (commit format in `.workflow.conf`).
5. If the fix needs a file that is not in the plan, or the root cause was wrong,
   STOP. Tell the developer what you found. Wait for approval again.
   After approval, add a line to "Changes from the plan" in the plan file.

## 6. Docs
Write in the style of `docs/WRITING.md`.
- The bug came from a trap that others can fall into → add it to `docs/pitfalls.md`.
- The fix changes a business rule → update `docs/domain.md`.
- The fix changes a step, a failure path, or a status of a flow → update its file in
  `docs/flows/`. Other docs: the "Keeping docs current" table in `AGENTS.md`.

## 7. Check
Run the check command in `AGENTS.md`. Fix every failure.
Also run the tests that "Impact" lists for the users of the code you changed.

Tests protect the behavior that must not change:
- A fix changes one behavior: the bug. Change only the tests of that behavior, and
  write each one in "Test changes" in the plan, with the reason.
- Another test fails: the fix broke a behavior that must not change. Fix the code.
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

Ask the developer if the fix is done. When they say yes, use the `close-plan` skill.
Close the plan before the MR goes to its target. `scripts/docs-kit/check-plans.sh` fails otherwise.
Do the "Before you open the MR" steps in `docs/WORKFLOW.md`.
Run `TARGET=<MR target> ./scripts/docs-kit/check-workflow.sh` before you open the MR.

## 8. After the merge
Do the "After the MR is merged" steps in `docs/WORKFLOW.md`, if it has them.

A hotfix in the production branch must reach the development branch too:
1. Run `./scripts/docs-kit/check-hotfix.sh --fetch` on the development branch. It lists
   the production commits that development does not have.
2. Tell the developer, and offer to bring them over (merge or cherry-pick, as
   `docs/WORKFLOW.md` says). This is a new change: plan first, as always.
3. Say that features in progress on the development branch must adjust to the fix,
   for example a changed rule in `docs/domain.md`.

## 9. Summarise
Give: the root cause in one sentence, the fix, the new test, the docs changed,
and anything that differs from the approved plan.
