---
name: backfill-docs
description: Use when a project has code but its docs are empty or thin (docs/domain.md, flows, integrations, contracts, WORKFLOW.md, .docs-map), for example right after installing docs-kit on an existing project, or when the developer says "backfill the docs" or "continue the backfill".
disable-model-invocation: true
---

# Backfill the docs of an existing project

Project additions: if `.agents/custom/backfill-docs.md` exists, read it before you start.
Its steps add to this skill. If it and this skill disagree, the custom file wins.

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
1. `./scripts/docs-kit/code-map.sh` (all sections) or `./scripts/docs-kit/code-map.sh --path <area>`.
   It lists entry points, jobs, messaging, outgoing calls, env vars, contracts,
   tests, warning comments, and git facts. Every line is a lead, not a fact.
2. A code graph or a language server, if your tool has one: use it to trace callers
   and callees for the flows. Examples: the LSP tool, a CodeGraph MCP server.
   Without one, trace with grep and reading.
3. Read files only to confirm a lead. Read the parts you need, not whole folders.
4. Git history for the why: `git log -L <start>,<end>:<file>` or
   `git log -S '<code>' --oneline` for the commit that added a rule; then read the
   commit message. Task IDs in commit messages: read the task (for example with
   the ClickUp connector) if you have access.
5. The `ui.sh scan` and the `design-system` skill for the UI (separate batch).

## 1. Survey (first session, read-only)
1. Run `./scripts/docs-kit/code-map.sh`. Read `README` and existing docs that it lists.
   For each existing doc, decide where it goes: a kit folder (`docs/README.md`), or a
   folder of this project's own (`docs/MAP.md`). Do not force a doc into a kit folder
   that does not fit it. Propose the new folders with the batches.
   PRDs, personas, and roadmaps go to `docs/product/`. Marketing and brand text go to
   a folder of this project's own with "Check writing: no". Files that the app reads
   (grep the code for the path) go to the app's folder, not to `docs/`.
2. Propose the batches to the developer, smallest useful first:
   - **Batch 1, foundations**: `docs/WORKFLOW.md`, `.workflow.conf`, `docs/glossary.md`,
     the "Rules" in `AGENTS.md`, and the first `.docs-map` lines. For the branch rules,
     use the git section: branch prefixes, merge targets, cherry-picks, commit styles.
   - **One batch per area** from the `areas` section, for example `internal/billing`.
     It writes the area's rules in `docs/domain.md`, its flows, integrations,
     contracts, and pitfalls. Flows: every process that fits "When a process gets a
     flow doc" in `docs/README.md`, also inside one app (for example checkout, login). A folder `AGENTS.md` only if the area has special rules.
   - **UI batch** (if the app has a UI): the `design-system` skill.
3. For each batch, say what you will write and which sources you will use.
4. STOP. Wait for approval of the batch list.
5. After approval, save the list in `docs/backfill.md` (from
   `docs/_templates/backfill.md`) in the first batch. It tracks the batches across sessions.

## 2. Each batch
1. Read `docs/backfill.md`. Take the next open batch.
2. Plan it like any task (plan file, approval, worktree). The plan lists the docs
   to write and the sources.
3. Run `./scripts/docs-kit/code-map.sh --path <area>` for that area.
4. Write the docs with the templates in `docs/_templates/`, with evidence comments.
5. **Infer and confirm** the rules that the checks enforce: `.workflow.conf`,
   `.docs-map`, and the AGENTS.md rules. Show what you found and how sure you are.
   Example: "18 of 20 merges into staging came from cherry-pick/ branches".
   Write them only after the developer confirms. A wrong enforced rule blocks the whole team.
6. Update `docs/backfill.md`: batch done, the MR, the open TODO count.
7. Close the plan when the developer says done (skill `close-plan`).

## 3. Hand over (end of each batch)
List every `TODO why` and `TODO confirm` of the batch, with the file and line, so the
developer knows exactly what to answer. Their answers replace the TODOs in the next
batch or in a small follow-up change.

## 4. Finish
When every batch is done, tell the developer and list the TODOs that are still open.
In the last batch, delete `docs/backfill.md`. Keep it if TODOs are still open.
