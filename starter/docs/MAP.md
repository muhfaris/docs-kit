# This project's own docs folders

docs-kit never changes this file or the folders listed here.
The kit's own folders are in `docs/README.md`.
Every folder in `docs/` must be in one of the two lists.
`scripts/docs-kit/check-ai-config.sh` fails on a folder that is in neither.

Check writing: `yes` means `check-writing.sh` checks the folder against `docs/WRITING.md`.
Use `no` for text with a different reader and style, for example marketing or brand text.

| Folder | What goes in it | One file per | Template | Check writing |
|---|---|---|---|---|
<!-- Example rows:
| `docs/runbooks/` | How to deploy, roll back, rotate keys, and handle incidents | task | `docs/runbooks/_template.md` | yes |
| `docs/decisions/` | Decisions with their date, the options, and the reason | decision | `docs/decisions/_template.md` | yes |
| `docs/marketing/` | Marketing strategy, campaigns, and messages for each channel | campaign | — | no |
| `docs/brand/` | Brand voice and naming. Logo files go in the app, not here. | topic | — | no |
-->

## Add a folder
1. Check `docs/README.md` and this file first. Use an existing folder when one fits.
   Name a new folder by its kind of doc (`runbooks/`), not by a broad area (`technical/`).
2. Propose the folder to the developer in the plan. Give its name and one line on what goes in it.
   Say why no folder fits. Give the template and "Check writing". Wait for approval.
3. After approval, add a row here, and put the template in the folder as `_template.md`.

Files that the app reads (page text, logos, legal text shown in the app) are not docs.
Put them in the app's own folder, not in `docs/`.
