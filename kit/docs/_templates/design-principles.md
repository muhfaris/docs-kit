# Design principles: <app name>
approved: <!-- date, after the developer or designer approves it -->

<!--
docs-kit template for docs/ui/principles.md: the taste of this app, written so that
a person or an AI can follow it. The AI reads it before every design system change and
every mockup. If a general design rule or a skill (for example ui-ux-pro-max) disagrees,
this file wins.
- 3 to 5 principles. Each one costs something: it says what you give up. "The design is
  clean" costs nothing, so it decides nothing.
- IDs (D1, R1, X1) never change. Mark a removed entry "(retired)".
- Keep it under 8 KB.
-->

## Base design system
<!-- The public design system this app starts from, and why. Example:
- Ant Design: made for data-heavy work tools; tables, filters, and forms are ready.
  This app changes: one accent color, denser tables (D2), Bahasa Indonesia words.
-->

## Who it is for
<!-- The personas from docs/product/personas.md that drive the design, most important first,
     and the one fact about their context of use that matters most. Example:
- P-courier: one hand, in the sun, in a hurry. Every main action fits under the thumb.
- P-admin: expert, all day at a desk. Many orders on one screen.
-->

## Screen sizes
<!-- The sizes this app supports, the main one first (the main persona's device). The same
     list goes in UI_VIEWPORTS in .workflow.conf. A size not in the list is not checked. Example:
- Main: phone, 360x800 and 375x812 (couriers, P-courier).
- Not supported: tablet and desktop (the app runs only on the couriers' phones).
-->

## Principles
<!-- Each: a choice, what it costs, and how to see it in a screen. Example:
- D1 Fast over pretty. We give up animation and decoration. Seen as: no animation over
  150 ms, no image that is not information.
- D2 Dense for experts. We give up a gentle first use. Seen as: tables over cards, 20+
  rows visible at 1440 px, keyboard shortcuts for the main actions.
- D3 One main action per screen. We give up showing every option. Seen as: one primary
  button; other actions in a menu.
-->

## References
<!-- Apps or screens that do it right, and exactly what to take. Screenshots and notes go in
     docs/ui/references/. Example:
- R1 Linear, issue list (references/linear-list.png): take the density and the calm
  spacing; one color shows status. Do not take: the dark theme, the icons.
-->

## Anti-references
<!-- What this app must not look or feel like, and why. Often more useful than references.
     Start from the generic "AI look", and keep what applies. Example:
- X1 Admin dashboard templates: many cards of the same weight, so nothing stands out.
- X2 Big hero images on work screens: slow on cheap phones, and they push the work down.
- X3 The generic AI look: purple gradients, a shadow and large round corners on every
  card, everything centered, emoji in headings. It looks like every other generated app.
-->

## Neat by default
<!-- Rules that make a screen look tidy without design talent. Keep them unless a principle
     says otherwise, and change the numbers to the base design system's. Example:
- N1 Spacing only from the scale: 4, 8, 12, 16, 24, 32, 48.
- N2 At most 5 text sizes, and at most 2 font weights on one screen.
- N3 One accent color for actions. Other colors only for status (success, warning, error).
- N4 Borders 1 px. Thicker only for focus.
- N5 Align to one left edge. Labels and values line up.
- N6 Text contrast at least 4.5:1. Touch targets at least 44 px on mobile.
- N7 One primary button per screen or section.
-->

## Words and tone
<!-- Formal or casual, language, how to name actions and errors. Example:
- Bahasa Indonesia, casual but polite ("kamu"). Buttons are verbs: "Kirim", not "OK".
- An error says what happened and what to do next.
-->

## Must always hold
<!-- Accessibility and hard limits. Example:
- Text contrast at least 4.5:1. Touch targets at least 44 px.
- Works at 360 px wide.
-->

## Decisions
<!-- Design choices from plans that repeat. The same choice twice → propose a principle. Example:
- 2026-12-01 Order list: table over cards (D2). Plan: docs/plans/archive/...
-->
