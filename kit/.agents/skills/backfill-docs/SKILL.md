---
name: backfill-docs
description: Use when a project has code but its docs are empty or thin (docs/domain.md, flows, integrations, contracts, WORKFLOW.md, .docs-map), for example right after installing docs-kit on an existing project, or when the developer says "backfill the docs" or "continue the backfill".
---

# Backfill the docs of an existing project

Goal: docs a developer can check quickly, built in small batches, each with
evidence. A draft with honest TODOs is better than a full doc with guesses.

## Rules for every batch
- **Evidence for every claim.** After each rule, flow step, or quirk, add where
  it came from: `<!-- src: internal/billing/invoice.go:42 -->`,
  `<!-- src: commit 3f2a91c -->`, or `<!-- src: task CU-86abc123 -->`.
- **Never invent a reason.** No source for the why: write `<!-- TODO why -->`.
  A guess: write it, and mark it `<!-- TODO confirm -->`.
- **Copy, do not write from memory**: API specs and schemas come from real files.
- **Small batches**: one area per batch, one plan and one MR per batch. Do not
  read the whole codebase in one session.
- The normal rules apply: plan first, approval, AI worktree, commit as you go
  (`AGENTS.md`). Write in the style of `docs/WRITING.md`.

## Tools: cheap first
1. `./scripts/code-map.sh` (all sections) or `./scripts/code-map.sh --path <area>`.
   It lists entry points, jobs, messaging, outgoing calls, env vars, contracts,
   tests, warning comments, and git facts. Every line is a lead, not a fact.
2. A code graph or language server, if your tool has one (for example the LSP tool,
   or a CodeGraph MCP server): use it to trace callers and callees for the flows.
   Without one, trace with grep and reading.
3. Read files only to confirm a lead. Read the parts you need, not whole folders.
4. Git history for the why: `git log -L <start>,<end>:<file>` or
   `git log -S '<code>' --oneline` for the commit that added a rule; then read the
   commit message. Task IDs in commit messages: read the task (for example with
   the ClickUp connector) if you have access.
5. The `ui.sh scan` and the `design-system` skill for the UI (separate batch).

## 1. Survey (first session, read-only)
1. Run `./scripts/code-map.sh`. Read `README` and existing docs that it lists.
2. Propose the batches to the developer, smallest useful first:
   - **Batch 1, foundations**: `docs/WORKFLOW.md` and `.workflow.conf` (from the
     git section: branch prefixes, merge targets, cherry-picks, commit styles,
     CI config), `docs/glossary.md`, the "Rules" in `AGENTS.md`, first `.docs-map` lines.
   - **One batch per area** (from the `areas` section, for example `internal/billing`):
     its rules in `docs/domain.md`, its flows, its integrations and contracts, its
     pitfalls, a folder `AGENTS.md` only if the area has special rules.
   - **UI batch** (if the app has a UI): the `design-system` skill.
3. For each batch, say what you will write and which sources you will use.
4. STOP. Wait for approval of the batch list.
5. After approval, save the list in `docs/backfill.md` (from
   `docs/_templates/backfill.md`) in the first batch. It tracks the batches across sessions.

## 2. Each batch
1. Read `docs/backfill.md`. Take the next open batch.
2. Plan it like any task (plan file, approval, worktree). The plan lists the docs
   to write and the sources.
3. Run `./scripts/code-map.sh --path <area>` for that area.
4. Write the docs with the templates in `docs/_templates/`, with evidence comments.
5. **Infer, then confirm** for rules that the checks enforce (`.workflow.conf`,
   `.docs-map`, AGENTS.md rules): show what you found and how sure you are, for example
   "18 of 20 merges into staging came from cherry-pick/ branches". Write them only
   after the developer confirms. A wrong enforced rule blocks the whole team.
6. Update `docs/backfill.md`: batch done, the MR, the open TODO count.
7. Close the plan when the developer says done (skill `close-plan`).

## 3. Hand over (end of each batch)
List every `TODO why` and `TODO confirm` of the batch, with the file and line, so the
developer knows exactly what to answer. Their answers replace the TODOs in the next
batch or in a small follow-up change.

## 4. Finish
When every batch is done: tell the developer, list the TODOs that are still open,
and delete `docs/backfill.md` in the last batch (or keep it if TODOs are still open).
