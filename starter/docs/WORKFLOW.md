# How we work on this project

This file is project-owned. Each project writes its own steps here.
The kit skills `new-feature` and `fix-bug` read this file first.
If this file and a kit skill disagree, this file wins.

`.workflow.conf` has the branch rules in a form that `scripts/docs-kit/check-workflow.sh`
checks: in CI, and before every push if git hooks are on.
Keep the two files in agreement.

See `examples/` in the docs-kit repo for two filled-in projects.

## Branches
<!-- Each long-lived branch and what it holds. Example:
| Branch | What it holds |
|---|---|
| `main` | Code that is in production. |
-->

## Which branch do I start from?
<!-- Example:
| Work | Start from | Branch name | MR to | Then |
|---|---|---|---|---|
| New feature | `main` | `feature/<task>-<name>` | `main` | Nothing |
| Bug fix | `main` | `fix/<task>-<name>` | `main` | Nothing |
-->

## How to know where a bug is
<!-- Only if the start branch depends on it. Give commands the AI can run,
for example `git branch -r --contains <sha>`. End with: "If you are not sure, ask." -->

## Before you start a feature
<!-- Example:
1. Get the ClickUp task ID. Do not start without a task.
2. Run `git fetch origin`. Create the branch from the start branch in the table.
-->

## Before you fix a bug
<!-- Example:
1. Find out where the bug is.
2. Write a test that fails because of the bug.
-->

## Tests
<!-- How this project writes tests. Example: real database with Testcontainers, no mocks.
Give the helper to use and the reason. -->

## Before you open the MR
<!-- Example:
1. Run the check command in `AGENTS.md`.
2. Make sure the MR target is the one in the table.
-->

## After the MR is merged
<!-- Delete if nothing happens after a merge. Example: cherry-pick to staging. -->

## Things this project does not allow
<!-- Example:
- Do not change the database schema in a bug fix. Open a feature task.
-->
