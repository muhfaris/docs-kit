---
name: build-ui
description: Use together with new-feature or fix-bug when the change adds or changes a screen, a page, or a component. Covers the mockup in the plan, building with the design system, and the side-by-side comparison.
---

# Build UI: mockup → approval → build → compare

Project additions: if `.agents/custom/build-ui.md` exists, read it before you start.
Its steps add to this skill. If it and this skill disagree, the custom file wins.

Read `docs/ui/README.md` and `docs/ui/design-system.md` first.
If `docs/ui/design-system.md` does not exist, use the `design-system` skill first.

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
4. Use real text and real data shapes from the feature.
5. Run `./scripts/docs-kit/check-ui.sh`. Fix every failure.
6. Add the mockups to the "Design" section of the plan, and tell the developer to
   open them. The developer approves the mockups with the plan.
Small UI changes (a label, one field): describe the change in the plan instead of a mockup.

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
5. Tell the developer the paths of the `compare.html` pages. Attach the images to
   the MR (they are in `.ui-shots/`, which git ignores).

## 4. Close
The mockups stay with the plan. `./scripts/docs-kit/plan.sh close` moves them to the archive.
A new component or token: update the tokens file and `design-system.md` in this change.
