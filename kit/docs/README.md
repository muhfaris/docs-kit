# Docs index

This page shows where each kind of doc goes. Humans and AI tools use it to put things in the same place.

| Folder / file | Put here | One file per | Template |
|---|---|---|---|
| `domain.md` | What the business does, business rules and **why** | — (one file) | — |
| `glossary.md` | Business words and abbreviations | — (one file) | — |
| `flows/` | How data moves across services / systems: sequence diagram + field mapping | business flow | `_templates/flow.md` |
| `integrations/` | Each external or internal API we call: auth, endpoints, quirks, errors | external system | `_templates/integration.md` |
| `ui/` | UI work: design system, mockups, comparison (`ui/README.md`). The skill `design-system` writes `ui/design-system.md`. | project | `_templates/design-system.md`, `_templates/mockup.html` |
| `plans/` | One plan for each feature or bug fix. Closed plans move to `plans/archive/` (history). | task | `_templates/plan.md` (use `scripts/plan.sh new`) |
| `WORKFLOW.md` | This project's steps to start a feature, a bug fix, or a hotfix | — (one file) | — |
| `pitfalls.md` | Code that looks wrong but is on purpose; past incidents | — (one file) | — |
| `../contracts/` | Exact machine-readable shapes: OpenAPI specs, event JSON schemas | API / event | — |

## Rules for writing docs
- Style: follow `WRITING.md` (short sentences, one term per thing, clear rules).
- Write what the code **can't** tell you: the why, the business meaning, the traps.
  Don't list struct fields or function signatures; the code already has them.
- Exact shapes go in `contracts/`, not in prose.
- Only document this service's edges. Other services' internals belong in
  their own repo / the knowledge center; link to them.
- New file? Copy the template, keep its headings, delete sections that don't apply.
- Keep each file short enough to read in 2 minutes.
