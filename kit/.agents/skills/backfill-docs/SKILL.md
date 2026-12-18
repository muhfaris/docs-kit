---
name: backfill-docs
description: Use when a project has code but its docs/ (domain, flows, integrations, contracts, .docs-map) are empty or missing, e.g. right after installing the docs kit on an existing project.
---

# Draft docs for an existing project

Goal: a first draft a human can correct in one review, not a perfect doc.

## 1. Survey (read, don't write yet)
- Entry points: routes / handlers, consumers, scheduled jobs.
- Outgoing calls: HTTP clients, SDKs, queues published to. Each one is a
  candidate for `docs/integrations/` and `contracts/`.
- Business logic folders: the code that decides prices, statuses, and permissions.

## 2. Propose before writing
Send the developer a short list:
- integrations found (one doc each)
- flows found (one doc each)
- business rules found in code, each with "why: UNKNOWN"
- proposed `.docs-map` lines
Wait for them to confirm or correct the list.

## 3. Write drafts
- Write in the style of `docs/WRITING.md`.
- Use `docs/_templates/` for every integration and flow doc.
- Existing API specs or schemas in the repo or vendor docs → copy into
  `contracts/`. Never hand-write a vendor spec from memory.
- `docs/domain.md`: write each rule as found in code. Put `<!-- TODO why -->`
  where the reason isn't written down anywhere. **Never invent a reason.**
- Quirks: only ones visible in code (comments, special-case handling,
  retries turned off). Mark guesses with `<!-- TODO confirm -->`.
- Fill `.docs-map` with the confirmed lines.
- Add the terms you found to `docs/glossary.md`. Add wrong words you saw
  (synonyms for the same thing) to `.vale/styles/ProjectTerms/Terms.yml`.

## 4. Hand over
List every TODO so the developer knows exactly what to fill in.
Run the project's check command.
