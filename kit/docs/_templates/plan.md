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

## Tests
<!-- The tests to write, in the style of docs/WORKFLOW.md "Tests". -->

## Docs
<!-- Each doc to change (AGENTS.md "Keeping docs current"), or why none. -->

## Security review
<!-- Filled by the security-review skill: surfaces checked, findings, questions. -->

## Changes from the plan
<!-- During the build: date, what changed, why, and who approved it. -->

## Result
<!-- When closing: what was built, what differs from the plan, follow-up tasks. -->
