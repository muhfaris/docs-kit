---
status: __STATUS__
task: __TASK__
title: __TITLE__
created: __CREATED__
branch: __BRANCH__
closed:
---

# __TITLE__

## Goal
<!-- The request in one or two sentences, in your own words. -->
PRD: <!-- docs/product/prd/<feature>.md and the requirement IDs, or "none" for a bug fix or small change. -->

## Decisions
<!-- Each question you asked and the developer's answer. One line each. -->

## Options
<!-- Only if there was a real choice: the options, the one chosen, and why. Delete if none. -->

## Design
<!-- UI only (skill build-ui): each mockup in the folder next to this plan, with its
     screen, state, and app path. Viewports from docs/ui/design-system.md. Delete if no UI. -->

## Code
<!-- Each file to change or create, and what changes in it. -->

## Security
Risk: normal
<!-- Risk: high when the change touches login, permissions, payments, personal data, file
     uploads, input from outside (webhooks, partner APIs, public routes), or secrets.
     High → the security-review skill runs before the MR. -->
- Surfaces (`docs/threat-model.md`): <!-- S1, S3, a new surface, or none -->
- Sensitive data: <!-- which assets (A1...), or none -->
- New input or route: <!-- what, and who can reach it, or none -->
- Access check: <!-- which check, in which file, or none -->

## Impact
<!-- What this change touches outside its own code, and who uses it. A summary, not every file.
Only what others depend on: an exported function or its behavior, a table or column, an API
request or response, an event, an env var, config, or flag, a shared component or token, an
exported name, an error code that a client reads. Test: can other code, data, a system, or
a team break or behave differently because of it?
Not Impact: local or private names, comments, formatting, wording inside one screen or module,
a refactor with the same behavior. Then write one line: "None: internal change".
A parent plan: only the areas and their child plans. Each child plan has the details.
- Changes: modules, tables or columns, events, env vars, flags, tokens, shared components.
- Used by: the entry points that reach them, by kind, with a count. Example:
  API 4 (POST /orders, GET /cart, ...), job 1 (daily-report), pages 0.
- Found with: the command that gives the full list (code graph query, `go list`, `grep -rn`).
- Behavior that changes on purpose: one line each. Everything else must stay the same.
- Re-test: the tests or packages of the users above.
More than about 10 entry points: propose a parent plan with child plans, or a change in
steps (add the new next to the old, move the users, then remove the old).
A link that was hard to find (for example a job that reads a table): propose a line in
docs/pitfalls.md or docs/flows/, so the next change finds it. Never keep a map of all the
links in one file: it goes stale. The code is the source; this section is a snapshot. -->

## Tests
<!-- The tests to write, in the style of docs/WORKFLOW.md "Tests". Expected values come from
     the PRD, the contract, or this plan, not from what the code returns. -->

### Test changes
<!-- Each existing test that you change, replace, delete, or skip, and why. The reason names
     a behavior that changes on purpose (Impact). check-tests.sh matches its findings to
     this list. Example:
- `internal/pricing/discount_test.go` TestMaxDiscount: limit 5,000,000 → 10,000,000. Reason: PRD R3.
- `src/cart/total.test.ts`: deleted. Reason: the old total() is removed; covered by cart.test.ts.
-->

## Docs
<!-- Each doc to change (AGENTS.md "Keeping docs current"), or why none. -->

## Security review
<!-- Filled by the security-review skill: surfaces checked, findings, questions. -->

## Children
<!-- Only in a parent plan (plan.sh new --kind parent): the child plans, in order, one line
     each, with what each one delivers. Each child is one MR and fits in one session.
     Make each child with: plan.sh new --parent <this file>.
     plan.sh list shows their live status. Do not write the status here. -->

## Progress
<!-- The checkpoint. Update it after each step, after each decision, and before the session
     ends or gets long. A new session continues from here and from git, not from chat memory.
- Done:
- Next:
- Decisions (and why):
- Rejected (and why):
- Open questions:
- Files touched:
-->

## Changes from the plan
<!-- During the build: date, what changed, why, and who approved it. -->

## Result
<!-- When closing: what was built, what differs from the plan, follow-up tasks. -->
