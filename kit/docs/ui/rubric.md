# UI rubric

The fixed list to judge a screen against. The skill `design-audit` uses it for an audit.
The skill `build-ui` uses it to check a new screen before the developer sees it.
Judge from screenshots at each viewport (`./scripts/docs-kit/ui.sh look`), not from code.
This app's own rules come first: `docs/ui/principles.md` wins over this file.

## 1. This app's principles
- Does the screen follow each principle (D1, D2...) and avoid the anti-references (X1...)?
- Does it fit the persona's context of use (`docs/product/personas.md`)? For example:
  one hand and sun for couriers, 20+ rows for admins.

## 2. Hierarchy
- One thing stands out first, and it is the most important thing on the screen.
- One primary button per screen or section. Other actions look weaker.
- Headings, labels, and values have clearly different weights. Not everything is bold.

## 3. Neat by default (the numbers come from `principles.md`)
- Spacing only from the scale. The same gaps between the same kinds of things.
- At most about 5 text sizes and 2 weights on one screen.
- One accent color for actions. Other colors only for status.
- Borders thin (1 px), and only where they separate things. No border and shadow and
  background on the same box without a reason.
- Everything aligns to a few edges. Labels and values line up.

## 4. Each viewport
Judge only the sizes in `UI_VIEWPORTS` ("Screen sizes" in `principles.md`). A size that the
app does not support is not a finding: a phone app has no desktop findings.
- Mobile (about 375 px):
  - Nothing goes off the right edge.
  - No text in a narrow column of one or two words.
  - Amounts and IDs do not break in the middle.
  - Touch targets are at least 44 px. The main action is in reach of the thumb.
- Native apps: also at the largest system font size (Android font scale 2.0, iOS largest
  Dynamic Type). Text wraps instead of being cut off, and the main action stays reachable.
- Desktop (about 1440 px):
  - A line of text has about 45 to 90 characters.
  - Content does not stretch across the whole width without a reason.
  - No big empty areas.

## 5. Usability (after common usability heuristics, for example Nielsen's ten)
- Status: the user sees what is happening (loading, saved, failed).
- Words: the users' words, not internal or technical names; the same word for the same thing.
- Control: a way back or to cancel; a confirmation before a destructive action.
- Errors: they say what went wrong and what to do; they appear next to the field.
- Recognition: options and recent values are visible; the user does not need to remember them.
- States: empty, loading, error, and long-data states exist and look intended.

## 6. Accessibility
- Text contrast at least 4.5:1 (3:1 for large text).
- Color is not the only signal (status also has a word or an icon).
- Every input has a visible label. Focus is visible.

## Finding format
Each finding has:
- **Where**: the screen (path) and the viewport.
- **What**: what is wrong, in one sentence, as a user would notice it.
- **Rule**: the rubric line or the principle ID it breaks.
- **Severity**:
  - high: users cannot finish a task, or they make costly mistakes (wrong order, lost data).
  - medium: users lose time or get confused, but finish.
  - low: it looks untidy or inconsistent; no effect on the task.
- **Fix**: the smallest change, at the shared component or token if the problem repeats.
- **Selector**: a CSS selector of the element, so the report can mark it with a red box.
- **CSS** (when the fix is CSS): the CSS of the fix, so the report can show a preview.

The developer sees findings, not reads them: write them to a findings file and run
`./scripts/docs-kit/ui.sh report <findings.json>` (format in `scripts/docs-kit/ui-report.cjs`).
It makes `report.html`: each finding with the element marked, and a preview of the fix.

Skip taste opinions that no rule or principle supports. Say "Question for the developer"
instead, and show the two options.
