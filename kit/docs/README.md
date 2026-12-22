# Docs index

This page shows where each kind of doc goes. Humans and AI tools use it to put things in the same place.

| Folder / file | Put here | One file per | Template |
|---|---|---|---|
| `domain.md` | What the business does, business rules and **why** | — (one file) | — |
| `glossary.md` | Business words and abbreviations | — (one file) | — |
| `product/` | What the product must do and for whom: PRDs, personas, roadmap (`product/README.md`) | feature | `_templates/prd.md` |
| `flows/` | Multi-step processes: steps, failure paths, statuses, and how the data changes from step to step. See "When a process gets a flow doc". | process | `_templates/flow.md` |
| `integrations/` | Each external or internal API we call: auth, endpoints, quirks, errors | external system | `_templates/integration.md` |
| `ui/` | UI work: design system, mockups, comparison (`ui/README.md`). The skill `design-system` writes `ui/design-system.md`. | project | `_templates/design-system.md`, `_templates/mockup.html` |
| `plans/` | One plan for each feature or bug fix. Closed plans move to `plans/archive/` (history). | task | `_templates/plan.md` (use `scripts/docs-kit/plan.sh new`) |
| `WORKFLOW.md` | This project's steps to start a feature, a bug fix, or a hotfix | — (one file) | — |
| `pitfalls.md` | Code that looks wrong but is on purpose; past incidents | — (one file) | — |
| `threat-model.md` | Who can send input, what to protect, the places where input enters and the rules that must hold there. Read by the AI and by security audits. | — (one file) | `_templates/threat-model.md` |
| `../contracts/` | Exact machine-readable shapes: OpenAPI specs, event JSON schemas | API / event | — |
| `MAP.md` | This project's own folders (runbooks, decisions, marketing, and others). docs-kit never changes them. | — (one file) | — |

## Content that fits no folder
Use a folder of this project's own. The folders and their rules are in `MAP.md`.
Ask the developer before you add one, and add its row to `MAP.md`.
Name a folder by its kind of doc (`runbooks/`, `deployment/`, `decisions/`),
not by a broad area (`technical/`, `misc/`, `other/`). Broad folders collect big mixed files.
Do not force content into a folder above that does not fit it.

## Files the app reads are not docs
Some files are input for the app: page text, logos, images, and legal text.
Put them in the app's own folder (for example `apps/landing/content/`), not in `docs/`.
A doc can link to them.

## When a process gets a flow doc
A flow doc is for a process with at least one of these:
- It crosses two or more modules (also inside one app: order, payment, stock).
- It calls an external system (payment gateway, supplier, email provider).
- It has a background or delayed step (job, queue, webhook, a link that expires).
- It has statuses that change over time.

Examples: checkout to delivery, low stock to goods received, order refund,
login and token refresh, password reset.
A single create, edit, or delete screen needs no flow doc.

## Rules for writing docs
- Never write secrets: no keys, tokens, passwords, or real customer data.
  Name the setting instead, for example `JWT_SIGNING_KEY` from the environment.
- Style: follow `WRITING.md` (short sentences, one term per thing, clear rules).
- Write what the code **can't** tell you: the why, the business meaning, the traps.
  Don't list struct fields or function signatures; the code already has them.
- Exact shapes go in `contracts/`, not in prose.
- Only document this service's edges. Other services' internals belong in
  their own repo / the knowledge center; link to them.
- New file? Copy the template, keep its headings, delete sections that don't apply.
- Keep each file short enough to read in 2 minutes: about 8 KB (`DOC_MAX_KB` in
  `.workflow.conf`). `check-docs.sh` warns about a bigger changed doc.

## When a doc gets too big
- One topic per file. Split by what changes together, for example deploy steps in
  `deployment.md` and versions and tags in `release.md`.
- Do not split on your own. Propose the split in the plan: the new files, which
  sections move, and the sizes before and after. Wait for approval.
- After a split, fix the links to the moved sections.
- To find what to split or merge, run `./scripts/docs-kit/audit-docs.sh`,
  or ask for the `tidy-docs` skill.

## Reading a big doc
Read the headings first: `grep -n '^#' <file>`. Then read only the section you need.
