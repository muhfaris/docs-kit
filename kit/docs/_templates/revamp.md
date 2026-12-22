# UI revamp: <name>
started: <!-- date -->
status: active

<!--
docs-kit template for docs/ui/revamp.md: a revamp of an existing UI, screen by screen.
When every screen is "new", the developer archives this file in docs/plans/archive/ and
the target principles stay in docs/ui/principles.md.
-->

## Why
<!-- The problems with the current UI, with evidence: user complaints, support tickets,
     analytics, usability tests. One line each. -->

## Current principles: keep, change, or drop
<!-- The principles that the current UI follows today (read from the screens), and a
     decision with its reason. Example:
| Current principle | Decision | Reason |
|---|---|---|
| The main button is always bottom right | keep | Users know where it is |
| One task per screen, many steps | change | Users are experts now; too slow |
| A big illustration on every page | drop | Slow on cheap phones |
-->

## From → to
<!-- The direction of each change, so that each screen moves the same way. Example:
- Spacious → dense, because the main users are admins who use it all day (D2).
- Cards → tables for lists over 10 items.
-->

## Keep what users learned
<!-- Positions, words, and step orders that users rely on. Move one only with a reason here. -->

## Tokens
- Old tokens file: <!-- path, used by screens that are still "old" -->
- New tokens file: <!-- UI_TOKENS_FILE in .workflow.conf -->

## Screens
<!-- One row per screen. Paths: the app files of that screen (globs: * and **).
     Status: old, in-progress, or new. check-ui.sh checks the paths of "new" screens:
     no token that the new tokens file does not define (error), and for "in-progress"
     screens it warns. Order: the most used or most painful screens first. -->
| Screen | Paths | Status | Plan |
|---|---|---|---|
