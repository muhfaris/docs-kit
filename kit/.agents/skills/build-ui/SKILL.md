---
name: build-ui
description: Use together with new-feature or fix-bug when the change adds or changes a screen, a page, or a component. Covers the mockup in the plan, building with the design system, and the side-by-side comparison.
---

# Build UI: mockup → approval → build → compare

Project additions: if `.agents/custom/build-ui.md` exists, read it before you start.
Its steps add to this skill. If it and this skill disagree, the custom file wins.

Read `docs/ui/README.md`, `docs/ui/principles.md`, and `docs/ui/design-system.md` first.
- No `principles.md`, and the change adds a screen: use the `design-taste` skill first.
  Without principles, a mockup follows general taste, not this app's.
- No `design-system.md`: use the `design-system` skill first.
- `docs/ui/revamp.md` exists and lists this screen: follow it (section 1b).
A third-party design skill (for example `ui-ux-pro-max`) gives ideas only. The
principles win when they disagree.

## 0. Design brief (in the plan's "Design" section, before mockups)
1. **Who**: the persona from `docs/product/personas.md`. Add the one fact of their
   context of use that matters most here (one hand, in the sun, expert at a desk).
2. **Task flow**: the steps of the task in words, for example "scan → photo → sign → done".
   Make it shorter before you draw anything. A long flow is a UX problem that no
   layout fixes.
3. **Most important**: for each screen, the one thing the user must see or do first.
4. **Principles**: the IDs from `principles.md` that decide this screen (D1, D2).

Which way to show the final screen:
- A web app: HTML mockups (section 1). The browser draws them like the app.
- A native app that you can see on its real platform: previews in the real app
  (section 1n). The real platform is an Android emulator or device (`ui.sh android-shot`),
  or a web build (Expo Web, Flutter Web). HTML draws text, fonts, and native controls
  differently.
- Any other case (iOS only, desktop, no way to run it): HTML mockups at the device size
  (section 1). This is the default. Say in the plan: "HTML mockup: close to the app, not
  exact". Its tokens are in code? `ui.sh mockup` adds a block for a copy of the theme
  values. For a native app, also make a state `large-text` with every text size times 2.

## 1. Mockups (part of the plan, before approval)
The mockups are part of the plan. You can write them before approval, together
with the plan file. Save the plan as a draft first.
1. List the screens and, for each screen, the states: default, loading, empty,
   error, and any others the feature has.
2. For each screen and state: `./scripts/docs-kit/ui.sh mockup <plan file> <screen> <state>`.
3. Build the mockup with the tokens only (`var(--...)`), and mark each part with
   its React component: `data-component="Button" data-props="variant=primary"`.
   Use the components in `design-system.md`. A part that needs a new component:
   say so in the plan, and wait for the developer's approval.
4. Use real text and real data shapes from the feature, in the words and tone of
   `principles.md`. Design for the main screen size first (the first of `UI_VIEWPORTS`,
   "Screen sizes" in `principles.md`). Then check the other sizes in that list only.
5. **A new screen: 2 or 3 options.** Make them differ on one axis that a principle
   names, not in small details. Examples: dense or spacious, one step or many, table or cards.
   Name them by state: `default-a`, `default-b`. In the plan, give each one a line: the
   principles it follows and what it gives up. Recommend one. Make the other states
   only for the option that the developer picks.
6. Run `./scripts/docs-kit/check-ui.sh`. Fix every failure.
   Run `./scripts/docs-kit/ui.sh look <the mockups>` and check them with
   `docs/ui/rubric.md` before the developer sees them. Fix what breaks a rule.
7. Add the mockups to the "Design" section of the plan, and tell the developer to
   open them. The developer approves the mockups with the plan.
8. Write the choice in the plan's "Design" section: "Design decision: option B (D2), because
   <the developer's reason>". The reason is the developer's words, not yours.
Small UI changes (a label, one field): describe the change in the plan instead of a mockup.

## 1n. Native apps: preview first (when you can see the real platform)
The developer sees the proposed screen in the real app before you build it. Directions
and A/B pairs stay in HTML (`design-taste`): they are cheap, and a rough look is enough
to choose. A preview is for the final screen only. A preview is
the proposed screen built with the app's own components and theme, reachable only in a
development build. It has two approvals:

1. **Plan, with a "Preview" step.** Send the plan as usual: the design brief (section 0),
   what changes on each screen, and the step "build previews". STOP for approval.
2. **Build the previews only** (after approval, in the AI worktree):
   - Follow how this project adds a screen. Read the navigation code first. Examples:
     - Expo Router: a file in `app/__preview__/`.
     - React Navigation: register the screen only when `__DEV__` is true.
     - Other setups: a switch for development only.
     `.agents/custom/build-ui.md` can name this project's way; then follow it.
   - Mark each preview: "__preview__" in its path or route name, or the comment
     `docs-kit:preview` in the file. `check-ui.sh` finds previews by these marks.
   - A preview never shows in a production build, and it never changes the real screen.
   - Options are already chosen in HTML. Build a preview only of the chosen one.
3. **Show them, current next to proposed:**
   - Expo Web: `./scripts/docs-kit/ui.sh look /orders /__preview__/orders`
     (`UI_DEV_URL`, for example `http://localhost:8081`).
   - Android: `./scripts/docs-kit/ui.sh android-shot orders-now --open <deep link>` and
     `./scripts/docs-kit/ui.sh android-shot orders-new --open <deep link to the preview>`,
     also with `--font-scale 2.0`. No deep link: ask the developer to open each screen.
   - Judge them with `docs/ui/rubric.md` first. Show the developer the `look.html` page
     and the screenshots, or a visual report (`ui.sh report`).
   STOP. The developer approves the preview, or asks for changes. Change the previews
   until the developer approves one.
4. **Build:** move the approved preview into the real screen. Delete every preview and
   its route. `check-ui.sh` fails on an MR to a long-lived branch that still has one.

## 1b. A screen in a revamp (`docs/ui/revamp.md`)
- Follow its "From → to" and "Keep what users learned". Moving a frequent action, a
  word, or a step needs a reason in the plan.
- Show the change before you build. Web: run `./scripts/docs-kit/ui.sh shots <mockup> <current app path>`:
  the mockup next to the screen today. Native: the preview next to the screen today (section 1n).
- Make the plan with `./scripts/docs-kit/plan.sh new --parent docs/ui/revamp.md --screen "<screen>"`.
  Then `plan.sh` keeps the screen's status in `revamp.md`: `in-progress` with the plan,
  `new` when it closes as done. `check-ui.sh` then checks its files for old tokens.

## 2. Build (after approval)
- Build each part with the component that the mockup names. Do not make a new
  version of a component that exists.
- Use the tokens for every color, size, space, and radius. No raw values.
- Build every state in the mockups, and every breakpoint in `design-system.md`.
- If the build must differ from the approved mockup, STOP. Tell the developer
  what and why. After approval, add it to "Changes from the plan".

## 3. Compare
1. Start the dev server (in a worktree, on another port: `UI_DEV_URL`).
2. For each mockup: `./scripts/docs-kit/ui.sh shots <mockup> <app path for that state>`.
   To show a state (empty, error), use test data or a query parameter that the
   plan names. Do not change app code only for the screenshot.
3. Look at each `compare.html`. List every difference you see: layout, spacing,
   color, text, missing state.
4. Fix the differences, or ask the developer about each one you think is correct.
A native app: compare the built screen with the approved preview. Use `ui.sh look` on
Expo Web, and `ui.sh android-shot <screen>` on Android at font scale 1.0 and 2.0.

5. **Self-check with the rubric.** Run `./scripts/docs-kit/ui.sh look <app paths>`
   for the new screens, and for the screens that use a shared component you changed
   ("Impact"). Judge them with `docs/ui/rubric.md`, at each viewport. Fix each finding
   of high or medium severity. Stop after two rounds, and list what is left.
6. Tell the developer the paths of the `compare.html` and `look.html` pages. Show the
   findings left as a visual report: a findings file and `./scripts/docs-kit/ui.sh report`
   (see `docs/ui/rubric.md`), not as text only. Attach the images to the MR (they are in `.ui-shots/`, which git ignores).
7. A correction from the developer, for example "the border is too thick" or "too big
   on a phone": fix it. Then propose a rule for it in `docs/ui/principles.md` ("Neat by
   default" or "Decisions"). The next screen then gets it right without the correction.

## 4. Close
The mockups stay with the plan. `./scripts/docs-kit/plan.sh close` moves them to the archive.
A new component or token: update the tokens file and `design-system.md` in this change.
Design decisions: if the same choice is in two plans, propose a principle to the
developer, and add the decision to "Decisions" in `docs/ui/principles.md`.
