# UI audits

UI audits that the team keeps: one folder for each audit.

```
docs/ui/audits/
  2026-12-23-login/
    report.html      the visual report (open it in a browser)
    findings.json    the findings, the source of the report
    img/             the screenshots that the report shows
```

## Rules
- Folder name: `<yyyy-mm-dd>-<scope>`, for example `2026-12-23-login` or `2026-12-23-checkout-mobile`.
- Keep the three parts together. `report.html` loads its images from `img/`.
- An audit is a snapshot of that day, like an archived plan. It is not the current state
  of the app. Run a new audit to see the current state.
- The skill `design-audit` makes each audit in `.ui-shots/` (git ignores it). It copies
  the folder here only when the developer wants to keep it, with a small plan.
- To compare after the fixes: run the same audit again, and keep it as a new folder.

## Size
The screenshots are crops around each finding, so most audits are small.
Over about 5 MB: keep the images of the findings, and drop the "what works well" images.
Do not drop all images: a later run shows the app of that later day, not the old one.
