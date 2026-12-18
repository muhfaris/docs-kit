---
source: __SOURCE__
tokens: __TOKENS__
approved:
---

# Design system

The UI rules of this app. The values live in the tokens file (`__TOKENS__`).
The app and every mockup import that file, so both use the same values.
Change a value in the tokens file, never in a component.

## Source
<!-- Where the design system came from: app code (which files), Figma (file link),
     HTML design (which files), or a new proposal. One or two lines. -->

## Tokens
<!-- One row per group. The exact values are in the tokens file; do not copy them here.
     Required names (mockups and the template use them):
     --color-bg, --color-surface, --color-text, --color-text-muted, --color-border,
     --color-primary, --color-on-primary, --color-danger, --color-success, --color-warning,
     --font-sans, --font-size-sm, --font-size-md, --font-size-lg, --font-size-xl,
     --space-1 .. --space-8, --radius-sm, --radius-md, --radius-lg, --shadow-sm, --shadow-md -->
| Group | Names | Use for |
|---|---|---|

## Components
<!-- One row per component that already exists. The AI reuses these before it makes a new one. -->
| Component | File | Use for | Variants |
|---|---|---|---|

## Patterns
<!-- How this app does common things. One line each, with the component. Examples:
     Forms: label above the field, error below it (FormField).
     Lists: Table on desktop, Card list below 768px (DataTable).
     Loading: Skeleton for content, Spinner only inside buttons.
     Empty: EmptyState with one action.
     Errors: ErrorState with a retry button. -->

## Breakpoints
<!-- The widths the app supports, for example: mobile 375, tablet 768, desktop 1440. -->

## Do not
<!-- The mistakes to stop. Examples:
     Do not write raw colors; use the tokens (check-ui.sh fails on them).
     Do not add a second button component. -->

## Conflicts found
<!-- Only while it is a draft: values that do not agree between sources, and
     the developer's decision for each. Delete the section after approval. -->
