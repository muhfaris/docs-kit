# How we work on Project A

This file is project-owned. The kit skills `new-feature` and `fix-bug` read
this file first. If this file and a kit skill disagree, this file wins.
`.workflow.conf` has the same rules in a form that `scripts/docs-kit/check-workflow.sh` checks.

## Branches
| Branch | What it holds |
|---|---|
| `main` | Code that is in production. |
| `staging` | `main` plus work that is in test and not released yet. |

Rule: `main` must never get unreleased work from `staging`.
That is why new work starts from `main`, and reaches `staging` by cherry-pick.

## Which branch do I start from?
| Work | Start from | Branch name | First MR to | Then |
|---|---|---|---|---|
| New feature | `main` | `feature/<task>-<name>` | `main` | Cherry-pick to `staging` |
| Bug that is in production | `main` | `fix/<task>-<name>` | `main` | Cherry-pick to `staging` |
| Bug only in `staging` (code not released yet) | `staging` | `staging-fix/<task>-<name>` | `staging` | Nothing |

## How to know if a bug is in production or only in staging
1. Find the commit that added the wrong code: `git log -S '<wrong code>' --oneline`.
2. Check if `main` has that commit: `git branch -r --contains <sha>`.
3. If `origin/main` is in the list, the bug is in production. Start from `main`.
4. If only `origin/staging` is in the list, the bug is only in staging. Start from `staging`.
5. If you are not sure, ask the developer. Do not guess.

## Before you start a feature
1. Get the ClickUp task ID.
2. Run `git fetch origin`.
3. Create the branch from `origin/main`:
   `git switch -c feature/<task>-<name> origin/main`.

## Before you fix a bug
1. Find out where the bug is. Use the steps in "How to know if a bug is in production".
2. Write a test that fails because of the bug.
3. Create the branch from the branch in the table.

## After the MR to `main` is merged: cherry-pick to staging
1. Run `git fetch origin`.
2. Create a branch from `origin/staging`:
   `git switch -c cherry-pick/<task>-<name> origin/staging`.
3. Copy each commit with `-x`: `git cherry-pick -x <sha>`.
   The `-x` adds the original commit ID. The check needs it.
4. If a conflict occurs, stop. Tell the developer which files conflict.
5. Open the MR to `staging`.

## Before you open the MR
1. Run `make check`.
2. Make sure the MR target is the one in the table.
