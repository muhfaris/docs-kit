---
name: design-system
description: Use when the project has UI but no docs/ui/design-system.md yet, before the first UI feature, or when the developer asks to create or update the design system (tokens, colors, fonts, spacing, components). Builds it from the app code, a Figma file, or HTML designs.
---

# Create or update the design system

Project additions: if `.agents/custom/design-system.md` exists, read it before you start.
Its steps add to this skill. If it and this skill disagree, the custom file wins.

The design system is the tokens file (`UI_TOKENS_FILE` in `.workflow.conf`) and
`docs/ui/design-system.md`. Read `docs/ui/README.md` and `docs/ui/principles.md` first.
No `principles.md`? Use the `design-taste` skill first: tokens carry the taste
(density, contrast, tone), so they follow the principles.
This is a change to the project: the plan-first rule in `AGENTS.md` applies.

## 1. Find the source (read-only)
Ask the developer which source is the truth, with your suggestion:
- **App code**: the app runs already. Use this when it exists. It is what users see.
- **Figma**: a file link. Read only its variables and styles (with the Figma
  connector, the variable definitions), not every frame. Frames cost many tokens.
- **HTML design files**: which files.
- **Nothing yet**: propose a small set that follows `principles.md`. If the project has
  the `ui-ux-pro-max` skill, use it for ideas only; the principles win.
- **A revamp** (`docs/ui/revamp.md`): make a new tokens file next to the old one, from
  the target principles. Keep the old file for the screens that are still `old`.
  After approval, `UI_TOKENS_FILE` points to the new file, and `revamp.md` names both.
More than one source: ask which one wins when they disagree.

## 2. Collect (read-only, cheap first)
- App code or HTML: run `./scripts/docs-kit/ui.sh scan` (or `./scripts/docs-kit/ui.sh scan <paths>`).
  It counts the values in use. Read files only to confirm what the counts show.
- Existing CSS variables or a Tailwind theme are already tokens. Keep their values.
- List the existing components (`ui.sh scan` shows the components folders).
  Open a component only to learn its variants.

## 3. Propose (STOP for approval)
Send the developer:
- The token table. Each required name is in `docs/_templates/design-system.md`.
  Give its value and its source. Example: "--color-primary: #0a5bd3 (214 times,
  buttons and links)".
- For each group, the principle it follows (for example spacing from D2 "dense for experts").
- Values that appear only a few times and look like mistakes. Suggest the nearest token.
- Conflicts between sources, each with your suggestion.
- The components list, and what to call each part.
- How the app will load the tokens. Next.js: import the tokens file in
  `app/layout.tsx` or in the global CSS. Tailwind: map the theme to the variables.
Then STOP and wait for approval. Answer questions, change the proposal, wait again.

## 4. Write (after approval)
1. The tokens file at `UI_TOKENS_FILE`: one `:root { --name: value; }` block, grouped
   with comments. Dark mode, if the app has it: `[data-theme="dark"] { ... }`.
2. `docs/ui/design-system.md` from `docs/_templates/design-system.md`: source,
   token groups (names only, not values), components, patterns, breakpoints, do-nots.
   Set `approved:` to today's date.
3. Load the tokens in the app (as approved). Do not restyle existing components in
   this change. Replacing raw values in old code is a separate task.
4. Run `./scripts/docs-kit/ui.sh preview` and tell the developer to open
   `docs/ui/tokens-preview.html`.
5. Run the check command in `AGENTS.md`.

## Update later
A new token or component: add it to the tokens file and to `design-system.md` in
the same change as the code that needs it. Ask the developer first.
