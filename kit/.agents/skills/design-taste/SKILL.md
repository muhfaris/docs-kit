---
name: design-taste
description: Use when the project has UI but no docs/ui/principles.md, before a design system or the first mockup, when the developer asks to define the look and feel, the taste, or the design principles, or to plan a UI revamp ("revamp", "redesign", "rombak UI").
---

# Design taste: users → base system → directions → principles → user test

Project additions: if `.agents/custom/design-taste.md` exists, read it before you start.
Its steps add to this skill. If it and this skill disagree, the custom file wins.

Act as the designer. The developer is the product owner, and in many teams not a designer.
- Do not ask for design words ("what style do you want?"). Ask about the users and
  their work. Then show options, recommend one, and explain why with facts about the users.
- People who cannot describe a design can still pick between two. Let them pick.
- Write the result in words that a person or an AI can follow:
  `docs/ui/principles.md` (template `docs/_templates/design-principles.md`).
- The plan-first rule in `AGENTS.md` applies. Make a plan for this work first
  (`plan.sh new`). Mockups in the plan folder are part of the plan. Write the
  principles after approval.

Pick the mode, and say which one you picked:
- **New**: the app has no UI yet.
- **Existing**: the UI exists and the developer likes its direction.
- **Revamp**: the UI exists and the developer wants to change it.

## 1. Personas and context of use (every mode)
1. Read `docs/product/personas.md`. Each persona that uses the UI needs a "Context of use":
   device, place, how many times a day, skill, and limits. These decide the design.
2. Missing parts: ask the developer. Do not invent them. Propose the additions to
   `personas.md` with the principles.
3. **Screen sizes.** From the personas' devices, decide which sizes the app supports,
   and which one comes first (the main persona's device). Examples:
   - a phone app: `360x800 375x812`
   - a desktop-only work tool: `1280x800 1440x900`
   - a website for everyone: `375x812 768x1024 1440x900`
   Propose them for "Screen sizes" in `principles.md` and for `UI_VIEWPORTS` in
   `.workflow.conf`, main size first. Every screenshot command uses `UI_VIEWPORTS`.

## 2. Mode New: lead the design
Each step ends with a choice for the developer, with your recommendation and the reason.

1. **Ask about the users, not the design.** In rounds of 2 or 3 questions:
   - Who uses it, where, on which device, and how many times a day?
   - What is the main task, and the hardest moment in it?
   - What must users feel: fast, sure, calm, or something else?
   - Fixed limits: brand colors, languages, devices, accessibility.
2. **Propose a base design system.** Pick 2 or 3 public ones that fit the users, and
   recommend one. Examples:
   - data-heavy work tools, admin: Ant Design, Carbon, or Polaris
   - Android apps for field work: Material Design 3
   - iOS apps: Apple Human Interface Guidelines
   - forms for everyone: GOV.UK Design System
   - React web apps: shadcn/ui or Radix.

   A documented system is a better base than your memory of popular apps: it has
   rules and reasons that you can follow exactly.
3. **Show 3 directions.** On top of the chosen base, make the same main screen 3 times.
   Use the same real data in each: long names, big numbers, every status. Make them really
   different in character, for example "dense work tool", "calm and clear", "friendly".
   - Save them as `docs/plans/<plan>/directions/<a|b|c>-<name>.html`. Each file has
     its own CSS variables at the top. They are sketches, not app code.
   - Directions are HTML on every platform, also for native apps: three directions as
     app code cost too much just to choose a mood. Make them at phone width for a phone
     app. The skill `build-ui` checks the exact screen later, in the real app when it can.
   - Run `./scripts/docs-kit/ui.sh look <the 3 files>` and look at the screenshots at
     each size yourself. Check them with `docs/ui/rubric.md` (sections 2 to 4). Fix
     what breaks a rule before you show them.
   - For each direction, one line: who it suits, and what it gives up.
   - Recommend one, with the reason from step 1 ("B: couriers use one hand in the sun").
   - The developer picks. "I like B, I do not know why" is a good answer.
4. **Narrow with A/B pairs.** Inside the chosen direction, show 3 to 5 small pairs, side
   by side (`ui.sh look`). Examples: tight or loose spacing, strong or soft buttons,
   table or cards, one accent color or two. Recommend one of each pair.
5. **Write the principles** from the choices (section 5). Each choice that repeats
   becomes a principle. Name the base design system. Add the neat-by-default rules
   of the template.
6. **Write a user test.** From `docs/_templates/user-test.md`: 3 to 5 tasks for real
   users on the chosen direction, and what to watch. A recommendation is a guess until
   users try it.

## 3. Mode Existing: read the UI first, and ask after that
1. Run `./scripts/docs-kit/ui.sh scan`. Take screenshots of 3 to 5 main screens with
   `./scripts/docs-kit/ui.sh shots` if the dev server runs, or read the main screen files.
2. Write down the principles that the UI already follows. Example: "every list is a table",
   "one primary button, bottom right", "no animation". Each with the screens that show it.
3. Ask the developer: which of these are on purpose, and which are accidents?
4. Ask the questions of mode New (step 1) that the screens do not answer.
   Where the developer is not sure, show A/B pairs (mode New, step 4).

## 4. Mode Revamp: current state, evidence, target, order
Make `docs/ui/revamp.md` from `docs/_templates/revamp.md`, and the target principles.
1. **Evidence first.** Ask for the reasons: user complaints, support tickets, analytics,
   tests. A revamp for taste alone still needs a reason per change. Write it in "Why".
2. **Current principles** (as in mode Existing, step 2). For each one, the developer
   decides: keep, change, or drop, with a reason.
3. **From → to**: the direction of each change. Is the developer not sure? Then show
   2 or 3 target directions for one main screen. Put a screenshot of the screen today
   next to them (mode New, steps 3 and 4). The target principles go in `docs/ui/principles.md`.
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
- The base design system, and what this app does differently.
- 3 to 5 principles. Each one says what it gives up and how to see it in a screen.
  Drop a principle that costs nothing ("clean", "modern", "user-friendly").
- The neat-by-default rules of the template, changed only with a reason.
- References and anti-references, each with "why". Screenshots go in
  `docs/ui/references/` (see its README).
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
