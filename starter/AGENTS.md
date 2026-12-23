# __NAME__

__DESC__

## Commands
- Check everything: `__CHECK__` ← ALWAYS run this before you say you're done,
  and fix every failure. Do not skip or disable a failing check.
- Docs check only: `./scripts/docs-kit/check-docs.sh`

## Before any code change (always, also for small fixes)
1. Read `docs/WORKFLOW.md`. It says which branch to start from, how to write
   tests here, and what to do after the merge.
2. Send the developer a plan: the goal, the branch, each file you will change,
   who uses what you change (Impact), the tests, and the docs. Then STOP and wait for approval.
   - Before approval, work read-only. Do not create, edit, or delete files.
     Exception: if the developer says "save the plan", save it as a draft with
     `./scripts/docs-kit/plan.sh new ... --status draft`. UI mockups in the plan folder
     are part of the plan (skill `build-ui`).
   - Approval is a clear yes from the developer ("go", "ok", "lanjut").
     A question or a comment is not approval. Your own message is never approval.
   - Approval covers only the plan. To change a file that is not in the plan, ask again.
   - Skip the plan only if the developer says so for this task.
   - After approval, work in your own AI worktree, not in the developer's folder:
     `./scripts/docs-kit/worktree.sh new --plan <plan file> ...`. The plan is its first commit.
     Close the plan when the developer says the work is done. See `docs/plans/README.md`.
     Remove the worktree only after the developer says yes.
   - In a worktree, run git as `git -C <worktree path> ...`. Commit your work there
     as you go. Never push a branch with uncommitted changes.
   - At the start of a task, run `./scripts/docs-kit/plan.sh list`. Continue an existing plan.
3. Do not write code on a branch until `./scripts/docs-kit/check-workflow.sh` passes.
4. If your case is not in `docs/WORKFLOW.md`, ask the developer. Do not guess.
5. Tests protect the behavior that must not change. Change a test only for a behavior
   that the plan changes on purpose, and write why in the plan ("Test changes").
   A test that fails for other behavior means the code is wrong. Never make a test
   weaker to pass it. Not sure? Ask.
<!-- Add one line for each rule that a mistake makes expensive. Example:
- New work starts from `main`, never from `staging`.
-->

## Talking with the developer
- If the task is not clear, ask up to 3 questions, each with your suggested answer. Then plan.
- If there is a real choice, show 2 or 3 options in the plan and recommend one.
- If the developer asks what you can do, or has no task yet, use the `what-can-you-do` skill.
- The guide for developers is `docs/AI.md`.

## Rules (whole project)
<!-- Max ~10 project-wide rules. Folder-specific rules go in that folder's AGENTS.md. -->
-

## Where to find more (open only when the task needs it)
- Where each kind of doc goes + templates → `docs/README.md`
- A doc over 8 KB: read its headings first (`grep -n '^#' <file>`). Next, read only the section you need.
- How to write docs (short sentences, clear rules) → `docs/WRITING.md`.
  Follow it for every doc, AGENTS.md, and SKILL.md you write.
- What the business does, rules and why → `docs/domain.md`
- What the product must do and for whom (PRD, personas, roadmap) → `docs/product/`.
  Read the PRD before you plan a feature.
- Business words → `docs/glossary.md`
- Multi-step processes (checkout, procurement, login, password reset) → `docs/flows/`.
  When a process gets a flow doc: `docs/README.md`
- Any external API (read BEFORE changing its client) → `docs/integrations/<name>.md`
- Exact payloads (API specs, event schemas) → `contracts/`
- Long or big work → `docs/plans/README.md`. Update the plan's "Progress" after each step.
  Continue from the plan and git. Ask when the chat, the plan, and git disagree.
  Split a big task into a parent plan and child plans.
- `docs/plans/archive/` is history: what the team planned then. Do not use it as
  the source of truth. The code and the other docs are the truth.
- UI: design system, mockups, side-by-side comparison → `docs/ui/README.md`
- This project's own docs folders (content that fits no kit folder) → `docs/MAP.md`
- Known traps and why the code looks "strange" → `docs/pitfalls.md`
- Security: who can send input, what must stay true, what to protect → `docs/threat-model.md`.
  Read the surfaces that your change touches. No file yet? Offer to draft it (skill
  `security-review`). Never write secrets in code or docs.
- Other services and the company-wide map → knowledge center (sheknows)
- Step-by-step procedures → `.agents/skills/`. This project's additions to them → `.agents/custom/`
- Folder-specific rules → the `AGENTS.md` inside that folder

## Keeping docs current
Docs change in the SAME change as the code. The enforced map is `.docs-map`.

| If you change… | Also update… |
|---|---|
| a business rule | `docs/domain.md` (rule + why) |
| what a feature must do (scope, requirements) | its PRD in `docs/product/prd/`. Ask first: the product owner owns it. |
| a multi-step process: its steps, failure paths, statuses, or data | `docs/flows/<flow>.md` |
| a client for an external API | `docs/integrations/<x>.md` and/or `contracts/` |
| an event or API payload | `contracts/` |
| a new external system or new flow | new file from `docs/_templates/` |
| a trap you discovered | `docs/pitfalls.md` |
| a new route, webhook, upload, role, or kind of personal data | `docs/threat-model.md` (Surfaces, Principals, Assets). Ask first: the owners decide. |
| a kind of doc that fits no folder | a new folder. Ask first. List it in `docs/MAP.md` |
| a file that the app reads (page text, logo) | keep it in the app's folder, not in `docs/` |
| a UI component or token | the tokens file and docs/ui/design-system.md |
| how the team works (branches, MR targets, test style) | `docs/WORKFLOW.md` AND `.workflow.conf`, in the same change. They must agree. |

Never invent a business reason. If you don't know the why, ask the developer.
