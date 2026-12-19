# UI work

How this project keeps the UI consistent when the AI builds it.

## The three parts
| Part | File | Why |
|---|---|---|
| Design system | the tokens file (`UI_TOKENS_FILE` in `.workflow.conf`) and `docs/ui/design-system.md` | One place for colors, type, spacing, and the list of components |
| Mockup | `docs/plans/<plan>/<screen>--<state>.html` | The approved picture of a new screen. It uses the same tokens as the app. |
| Comparison | `.ui-shots/<plan>/<screen--state>/compare.html` | The mockup and the real screen, side by side, at each viewport |

## Order of work
1. **Design system first, once per project.** The skill `design-system` makes it
   from the app code, a Figma file, or HTML designs. The developer approves it.
2. **Mockup for each new screen and state**, as part of the plan.
   It links the tokens file and names the React component for each part.
   The developer approves the mockup with the plan.
3. **Build** with the components in `design-system.md`. No raw colors.
4. **Compare**: `./scripts/docs-kit/ui.sh shots <mockup> <app path>`. Fix the differences.
   Put the comparison in the MR.

The skill `build-ui` runs steps 2 to 4.

## Why mockups use the tokens file
A mockup with its own colors and spacing needs a translation into the app, and
the translation drifts. A mockup that uses the app's tokens and names the app's
components needs no translation.

## Commands
- `./scripts/docs-kit/ui.sh scan`: the colors, fonts, and sizes the code uses now
- `./scripts/docs-kit/ui.sh preview`: `docs/ui/tokens-preview.html`, every token on one page
- `./scripts/docs-kit/ui.sh mockup <plan file> <screen> <state>`: a new mockup from the template
- `./scripts/docs-kit/ui.sh shots <mockup> <app path>`: screenshots and the side-by-side page
- `./scripts/docs-kit/check-ui.sh`: mockups and new app code use the tokens

## Requirements
- `UI_TOKENS_FILE`, `UI_SRC`, `UI_DEV_URL`, and `UI_VIEWPORTS` in `.workflow.conf`.
- Playwright in the project (`npm i -D @playwright/test`) and a browser
  (`npx playwright install chromium`), or `UI_PLAYWRIGHT_ARGS='--channel chrome'`.
- For a worktree, run its dev server on another port and set
  `UI_DEV_URL=http://localhost:3001` for `ui.sh shots`.

## Optional: ui-ux-pro-max
A third-party skill (MIT) with UX rules and design recommendations.
It is useful for a NEW app with no design yet. Its instructions are large
(about 47 KB), so it is not installed by default.
Install: `install.sh . --with-ui-ux-pro-max` (pinned to upstream v2.11.0).
