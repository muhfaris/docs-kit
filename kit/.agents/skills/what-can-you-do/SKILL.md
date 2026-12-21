---
name: what-can-you-do
description: Use when the developer asks what you can do in this project, asks for help, greets you without a task, or is not sure how to start (also "bisa bantu apa", "apa yang bisa kamu lakukan").
---

# Show what you can do in this project

Project additions: if `.agents/custom/what-can-you-do.md` exists, read it before you start.
Its steps add to this skill. If it and this skill disagree, the custom file wins.

Work read-only. Do not change files.

## 1. Collect
1. Run `./scripts/docs-kit/ai-skills.sh`. It lists every skill in this project.
2. Read `docs/WORKFLOW.md`: the branches and the special rules.
3. Read the "Before any code change" section of `AGENTS.md`.
4. Run `./scripts/docs-kit/plan.sh list`: the plans that are not finished.
5. Run `./scripts/docs-kit/worktree.sh list`: the AI and developer worktrees.

## 2. Show the developer (short, one screen)
1. **What I can do here**: a table with one row per skill.
   Columns: task, example request the developer can type.
   Write the examples for THIS project (use real names from the code and docs).
2. **How a task goes**: one short line, for example:
   "Read → ask → plan → you approve → build, test, docs → you review the MR."
3. **Rules I follow here**: the two or three most important rules from
   `docs/WORKFLOW.md` (for example: the start branch, the test style).
4. **Open work**: the active plans and the `ai-` worktrees (folder, task, status),
   so the developer can continue one or clean one up.
5. **What helps me**: a task ID, the expected result, and an example input.

## 3. Ask
End with one question: "What do you want to do?"
