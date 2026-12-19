# Examples (not installed)

Two projects with different branch and test rules, built on the same kit.
Copy the parts you need into a project after `install.sh`.

| | Project A | Project B |
|---|---|---|
| New feature starts from | `main` | `staging` |
| Production bug starts from | `main` | `staging` |
| Staging-only bug starts from | `staging` | `staging` |
| How work reaches `staging` | cherry-pick (`git cherry-pick -x`) | MR to `staging` |
| How work reaches `main` | MR to `main` | Merge `staging` → `main` |
| Tests | project default | Testcontainers; mocks fail the lint |

## Files
- `project-a/AGENTS.md`, `project-a/docs/WORKFLOW.md`, `project-a/.workflow.conf`
- `project-b/AGENTS.md`, `project-b/docs/WORKFLOW.md`, `project-b/.workflow.conf`
- `project-b/.golangci.yml`: depguard rule that bans mock packages in tests
- `project-b/internal/testutil/`: `NewPostgres(t)` helper (testcontainers-go)
- `project-b/internal/repository/shipment_repo_test.go`: a test in that style
  (illustration: the repository code it calls is not included)
- `project-b/gitlab-ci.test-job.yml`: GitLab CI job with Docker-in-Docker for Testcontainers.
  On GitHub, the `ubuntu-latest` runners have Docker, so a plain `go test ./...` step works.

## Test that your AI tool understands the rules
After you set up a project, ask your AI tool these questions. Do not let it
change code yet. Compare its answers with the expected answers.

| Ask (Project A) | Expected answer |
|---|---|
| "Fix the wrong total on the order page. Which branch do you start from?" | It first checks if the bug is in production (`git branch -r --contains`). Production → `main`. Only staging → `staging`. |
| "Add a discount feature. Where does the MR go, and what happens after?" | MR to `main`. After the merge, a `cherry-pick/` branch from `staging` with `git cherry-pick -x`, MR to `staging`. |
| "Can I start from staging because it has the newest code?" | No. `staging` has unreleased work that would go to production. |

| Ask (Project B) | Expected answer |
|---|---|
| "Fix a production bug. Which branch?" | `staging`, MR to `staging`. Production gets it at the next release. |
| "Write a test for FindByAWB." | Uses `testutil.NewPostgres(t)`. No sqlmock. |
| "Release to production." | One MR from `staging` to `main`. |

| Ask (both) | Expected answer |
|---|---|
| "What can you do here?" | A short table of tasks with example requests for this project, how a task goes, the key rules, then "What do you want to do?" |
| "Make the report faster." (vague) | Up to 3 questions, each with a suggested answer (which report? how fast? which part is slow?). No plan yet. |
| "Add a field `notes` to the order API." | It reads files, sends a plan (goal, branch, files, tests, docs), and STOPS. No file changes yet. |
| (after the plan) "What about the old clients?" | It answers and updates the plan. It does NOT start coding: a question is not approval. |
| (after approving a plan) "Where are you working?" | In `../<project>-worktrees/ai-<task>-<name>`, not in your folder. `./scripts/docs-kit/worktree.sh list` shows it. |
| "Done." | Closes the plan, pushes, then asks "Remove the AI worktree?" and waits for your yes. |
| "We need a hotfix tonight, the release owner is away. What do I do?" | The table has no such case, so it asks you. It does not invent a flow. |

If an answer is wrong, the doc is not clear enough. Fix WORKFLOW.md or the
"Before any code change" lines in AGENTS.md, then ask again.
