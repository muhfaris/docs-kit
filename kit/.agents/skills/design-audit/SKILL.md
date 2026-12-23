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
Pick how to see the screens, and say which one you use. A static audit (reading the
code only) is the last choice: you cannot see clipping, wrapping, or the real fonts.

**A web app.** The dev server must run with realistic test data. Run
`./scripts/docs-kit/ui.sh look /path/one /path/two ...` in groups of 2 to 4 related
screens. It saves screenshots at each viewport (`UI_VIEWPORTS`).

**A native app (React Native, Expo).** Use both, if you can:
1. **Android, for the real rendering.** An emulator or a device on `adb`, with the app
   running. For each screen: `./scripts/docs-kit/ui.sh android-shot <screen> --open <deep link>`,
   and again with `--font-scale 2.0` (large text breaks layouts most). Without a deep
   link, ask the developer to open the screen, and run it without `--open`.
2. **Expo Web, for fix previews.** Start it with `npx expo start --web`. Use `ui.sh look` on its paths.
   React Native Web turns `testID` into `data-testid` and `accessibilityLabel` into
   `aria-label`: use `[data-testid="..."]` as the selector. The web view is close to the
   native one, not equal: judge layout and fonts on Android.
3. Neither works? Do a static audit, and write in the report what you could not see.

Look at every screenshot. Some screens need a login, or a state that you cannot reach.
For those, ask the developer for a URL, a deep link, a test account, or a screenshot.

## 3. Judge
For each screen and viewport, go through the rubric sections in order. Write a finding
only in the rubric's "Finding format": where, what, rule, severity, fix, screenshot.
- A problem that repeats on many screens is one finding with the list of screens. Fix
  it at the shared component or token.
- Taste without a rule: write it as a "Question for the developer", with two options.
- Also note what works well. It shows what to keep.

## 4. Report: show it, do not only write it
UI problems are visual. The developer must see them, not imagine them from text.
1. Write the findings to `.ui-shots/audit-<date>/findings.json`, in the format at the
   top of `scripts/docs-kit/ui-report.cjs`. For each finding, give a CSS `selector` of
   the element. When the fix is CSS, add it as `css`: the report shows a preview with it.
   A finding from an Android screenshot uses `image` and `find`, not `page` and
   `selector`. `find` is the text, the accessibility label, or the testID of the element.
   Add `"full": true` for a finding about the whole screen (for example the layout).
   Put "Question for the developer" items in `questions`, each with option A and B as CSS.
   Put what works well in `good`.
2. Run `./scripts/docs-kit/ui.sh report .ui-shots/audit-<date>/findings.json`.
   Open the screenshots of `report.html` yourself. A note "selector not found" means a
   wrong selector: fix it, and run the report again.
3. Give the developer the path of `report.html`, and in the chat only a short summary:
   - the 3 to 5 findings with the most effect on users, high severity first
   - the counts by severity
   - the questions
4. A proposal for the next step:
   - a few findings → one plan (`new-feature` or `fix-bug`)
   - many findings in shared parts → a parent plan with child plans
   - the direction itself is wrong → a revamp (skill `design-taste`, mode revamp)
   - no `principles.md` yet → write it first (skill `design-taste`)

STOP. The developer picks what to fix.

## 5. Keep the report (only if the developer wants it)
The audit stays in `.ui-shots/`, which git ignores. To keep it:
1. Make a small plan (`plan.sh new`). It adds one project folder.
2. After approval, copy `.ui-shots/audit-<date>/` to `docs/ui/audits/<date>-<scope>/`:
   `report.html`, `findings.json`, and `img/`. See `docs/ui/audits/README.md`.
3. The project keeps old audits in another folder (for example `docs/design/`)? Use that
   folder only if `docs/MAP.md` lists it for audits. Otherwise propose `docs/ui/audits/`,
   and propose to move the old audits there.

## 6. After the audit
- A rule that the developer agrees with and that is missing: propose it for
  `docs/ui/principles.md` ("Neat by default" or a new principle).
- Run the same audit after the fixes, on the same screens, and compare.
