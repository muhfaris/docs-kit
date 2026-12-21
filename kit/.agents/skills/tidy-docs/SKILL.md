---
name: tidy-docs
description: Use when the developer asks to tidy, clean up, audit, or slim down the docs ("tidy the docs", "rapikan docs"). Runs audit-docs.sh, then proposes splits, merges, updates, and deletions in a plan, and changes nothing before approval.
disable-model-invocation: true
---

# Tidy the docs: report → plan → approval → change

Project additions: if `.agents/custom/tidy-docs.md` exists, read it before you start.
Its steps add to this skill. If it and this skill disagree, the custom file wins.

Work read-only until the developer approves the plan.

## 1. Report
1. Run `./scripts/docs-kit/audit-docs.sh`. Show the developer the short version:
   the total of section 1, and each finding in one line.
2. For each finding, read only what you need to decide. Read headings first
   (`grep -n '^#' <file>`). Next, read the sections you need.

## 2. Plan
Create the plan with `./scripts/docs-kit/plan.sh new`, like any task.
In "Docs", list each change with the reason:

| Finding | Change to propose |
|---|---|
| A doc over the limit | Split it by what changes together. Give the new files, the sections that move, and the sizes before and after. |
| The same topic in two docs | Merge into one doc. Replace the other text with a link. |
| A doc older than its code | Check it against the code. List what is wrong. Ask for the **why** of a changed rule; do not invent it. |
| Only template text | Fill it from the code (ask for the why), or delete it. |
| A broad folder (`technical/`, `misc/`) | Move its files to folders named by kind of doc. Update `docs/MAP.md`. |
| Many old writing alerts | Rewrite the worst file in the style of `docs/WRITING.md`. One file at a time. |
| A big root `AGENTS.md` | Move details to `docs/` or to a folder `AGENTS.md`. Keep the pointers. |

Rules:
- Keep every fact. Tidying moves and shortens text. It does not drop rules.
- Do not change code. A doc that is wrong about the code is a finding, not a code fix.
- Keep batches small: up to about 5 docs in one plan.

STOP. Send the plan and wait for approval.

## 3. Change
After approval, follow the normal steps (`AGENTS.md`): the AI worktree, commits.
- Fix every link to a moved section: `grep -rn '<old file>' docs AGENTS.md .agents`.
- Update `.docs-map` when a doc moves or splits.
- Run the project's check command. Then run `audit-docs.sh` again, and put the
  sizes before and after in the plan's "Result".
