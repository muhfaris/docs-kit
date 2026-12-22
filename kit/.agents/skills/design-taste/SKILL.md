---
name: design-taste
description: Use when the project has UI but no docs/ui/principles.md, before a design system or the first mockup, when the developer asks to define the look and feel, the taste, or the design principles, or to plan a UI revamp ("revamp", "redesign", "rombak UI").
---

# Design taste: personas → principles → (revamp plan)

Project additions: if `.agents/custom/design-taste.md` exists, read it before you start.
Its steps add to this skill. If it and this skill disagree, the custom file wins.

You do not have taste for this app. The developer has it, but not yet in words.
Your job is to put it in words that a person or an AI can follow:
`docs/ui/principles.md` (template `docs/_templates/design-principles.md`).
The plan-first rule in `AGENTS.md` applies. Propose first. Write after approval.

Pick the mode, and say which one you picked:
- **New**: the app has no UI yet.
- **Existing**: the UI exists and the developer likes its direction.
- **Revamp**: the UI exists and the developer wants to change it.

## 1. Personas and context of use (every mode)
1. Read `docs/product/personas.md`. Each persona that uses the UI needs a "Context of use":
   device, place, how many times a day, skill, and limits. These decide the design.
2. Missing parts: ask the developer. Do not invent them. Propose the additions to
   `personas.md` with the principles.

## 2. Mode New: interview
Ask in rounds of 2 or 3 questions. Do not send a long questionnaire.
1. Which persona matters most, and what is their hardest moment with the app?
2. Name 2 or 3 apps or screens that feel right for this app. For each one: what exactly?
3. Name what this app must NOT feel like, and why.
4. Three pairs to choose from, for example: dense or spacious; calm or lively; guided
   steps or everything on one screen; formal or casual words. Ask why for each.
5. Hard limits: devices, contrast, languages, and brand colors that cannot change.
Then write the principles from the answers (step 5).

## 3. Mode Existing: read the UI first, and ask after that
1. Run `./scripts/docs-kit/ui.sh scan`. Take screenshots of 3 to 5 main screens with
   `./scripts/docs-kit/ui.sh shots` if the dev server runs, or read the main screen files.
2. Write down the principles that the UI already follows. Example: "every list is a table",
   "one primary button, bottom right", "no animation". Each with the screens that show it.
3. Ask the developer: which of these are on purpose, and which are accidents?
4. Ask the questions of mode New that the screens do not answer (anti-references, words).

## 4. Mode Revamp: current state, evidence, target, order
Make `docs/ui/revamp.md` from `docs/_templates/revamp.md`, and the target principles.
1. **Evidence first.** Ask for the reasons: user complaints, support tickets, analytics,
   tests. A revamp for taste alone still needs a reason per change. Write it in "Why".
2. **Current principles** (as in mode Existing, step 2). For each one, the developer
   decides: keep, change, or drop, with a reason.
3. **From → to**: the direction of each change. The target principles go in
   `docs/ui/principles.md`.
4. **Keep what users learned**: positions of frequent actions, words, and step orders.
   Moving one needs a reason in the file.
5. **Tokens**: the design system gets a new tokens file next to the old one (skill
   `design-system`, revamp). `UI_TOKENS_FILE` points to the new file. Old screens keep
   the old file until their turn.
6. **Screens and order**: list each screen with its paths and status `old`. A modal goes
   with the screen that opens it; a modal that many screens use is a shared component.
   Propose three phases:
   1. The new tokens and shared components (layout, buttons, forms, tables, the modal).
   2. One pilot screen, to test the principles.
   3. The other screens, the most used or the most painful first.
   Each screen is a child plan: `plan.sh new --parent docs/ui/revamp.md --screen "<screen>"`
   (`docs/plans/README.md`, "Big tasks"). One screen, or 2 or 3 small related ones, per plan.

## 5. Write the principles (STOP for approval first)
Send the developer the draft of `docs/ui/principles.md`:
- 3 to 5 principles. Each one says what it gives up and how to see it in a screen.
  Drop a principle that costs nothing ("clean", "modern", "user-friendly").
- References and anti-references, each with "why".
- Words and tone, and the limits that must always hold.
Then STOP and wait. Change it with the developer until they approve it.
After approval: write the files, set `approved:`, and commit with the plan's rules.

## Later
- The `build-ui` skill reads `principles.md` before every mockup and writes each design
  decision in the plan. When the same choice comes back, propose a new principle.
- A third-party design skill (for example `ui-ux-pro-max`) is a source of ideas only.
  When it disagrees with `principles.md`, the principles win.
- In a revamp, update the status of each screen in `docs/ui/revamp.md` when its plan
  closes. When all screens are `new`, propose to archive the file.
