---
name: design-audit
description: Use when the developer asks for a design or UX audit or review of the running app or of some screens ("audit the UI", "review the design", "cek desain", "kenapa UI-nya terasa kurang"). Takes screenshots, judges them against docs/ui/rubric.md and the principles, and reports. Changes no code.
disable-model-invocation: true
---

# Design audit: screenshots → rubric → report → plan

Project additions: if `.agents/custom/design-audit.md` exists, read it before you start.
Its steps add to this skill. If it and this skill disagree, the custom file wins.

Read-only. Judge what users see, from screenshots, against fixed rules. Change no code:
the fixes go through plans. Screenshots and the report go in `.ui-shots/`, which git
ignores: they are not changes to the project.

## 1. Scope
1. Ask which screens, or propose them: the 5 to 10 most used screens, and the screens
   that users complain about. Include one empty, one error, and one long-data state.
2. Read `docs/ui/rubric.md`, `docs/ui/principles.md` (if it exists), and the personas in
   `docs/product/personas.md`. No principles yet? Audit with the rubric only, and say
   that the result will be more general.

## 2. Look
1. The dev server must run with realistic test data. Ask the developer if it does not.
2. Run `./scripts/docs-kit/ui.sh look /path/one /path/two ...` in groups of 2 to 4
   related screens. It saves screenshots at each viewport (`UI_VIEWPORTS`).
3. Look at every screenshot. A screen that needs a login or a state that you cannot
   reach: ask the developer for a URL, a test account, or a screenshot.

## 3. Judge
For each screen and viewport, go through the rubric sections in order. Write a finding
only in the rubric's "Finding format": where, what, rule, severity, fix, screenshot.
- A problem that repeats on many screens is one finding with the list of screens. Fix
  it at the shared component or token.
- Taste without a rule: write it as a "Question for the developer", with two options.
- Also note what works well. It shows what to keep.

## 4. Report
Write it to `.ui-shots/audit-<date>.md`, and give the developer the summary:
1. The 3 to 5 findings with the most effect on users, high severity first.
2. All findings, grouped by severity. Inside each severity, group them by screen.
3. The questions for the developer.
4. What works well.
5. A proposal for the next step:
   - a few findings → one plan (`new-feature` or `fix-bug`)
   - many findings in shared parts → a parent plan with child plans
   - the direction itself is wrong → a revamp (skill `design-taste`, mode revamp)
   - no `principles.md` yet → write it first (skill `design-taste`)

STOP. The developer picks what to fix.

## 5. After the audit
- A rule that the developer agrees with and that is missing: propose it for
  `docs/ui/principles.md` ("Neat by default" or a new principle).
- Run the same audit after the fixes, on the same screens, and compare.
