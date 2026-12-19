# How we work on Project B

This file is project-owned. The kit skills `new-feature` and `fix-bug` read
this file first. If this file and a kit skill disagree, this file wins.
`.workflow.conf` has the same rules in a form that `scripts/docs-kit/check-workflow.sh` checks.

## Branches
| Branch | What it holds |
|---|---|
| `staging` | All finished work. Every branch starts here. |
| `main` | Production. It only gets code by a merge from `staging`. |

## Which branch do I start from?
| Work | Start from | Branch name | MR to |
|---|---|---|---|
| New feature | `staging` | `feature/<task>-<name>` | `staging` |
| Bug fix (staging or production) | `staging` | `fix/<task>-<name>` | `staging` |
| Release | — | `staging` itself | `main` |

Do not open an MR from a feature or fix branch to `main`.
To release, the release owner opens one MR from `staging` to `main`.

## Before you start a feature or a fix
1. Get the ClickUp task ID.
2. Run `git fetch origin`.
3. Create the branch from `origin/staging`:
   `git switch -c feature/<task>-<name> origin/staging`.

## Tests: use real dependencies, not mocks
We test against real services in containers (Testcontainers).
A mock can pass while the real SQL is wrong. A container catches that.

- For a test that needs PostgreSQL, use `testutil.NewPostgres(t)`.
- Do not use `sqlmock`, `testify/mock`, or `gomock`. The linter fails on them.
- Pure functions (no database, no network) need no container.
- Docker must run on your computer. In CI, the `test` job has a Docker service.

## Before you open the MR
1. Run `make check`. Docker must be on.
2. Make sure the MR target is `staging`.
