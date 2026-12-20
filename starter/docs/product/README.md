# Product docs

What the product must do, for whom, and in which order.
The AI reads these docs before it plans a feature.

| File | Put here | One file per | Template |
|---|---|---|---|
| `prd/<feature>.md` | One PRD for each feature: problem, users, requirements, out of scope | feature | `docs/_templates/prd.md` |
| `personas.md` | Who uses the product, and what each user needs | — (one file) | — |
| `roadmap.md` | What comes next, in order, and why | — (one file) | — |

## Rules
- A plan in `docs/plans/` points to its PRD with the line `PRD:`.
- A PRD says what and why. The plan says how. Do not put code design in a PRD.
- Business rules go in `docs/domain.md`. The PRD links to them.
- Marketing and brand text are not product docs. Use a folder of this project's own (`docs/MAP.md`).
