---
name: security-review
description: Use for a security review of the changes on a branch, when a plan has "Risk: high", or when the developer asks ("security review", "is this safe?", "cek keamanan"). Also drafts docs/threat-model.md when the project has none. Read-only; it changes no code.
---

# Security review of a change

Project additions: if `.agents/custom/security-review.md` exists, read it before you start.
Its steps add to this skill. If it and this skill disagree, the custom file wins.

Review only what this branch changes, against `docs/threat-model.md`. Read the code.
Never send requests to a running system, a deployed service, or real user data.
Change no code in this skill: findings become plan steps or new tasks.

## 1. Context
1. Read `docs/threat-model.md`. If it does not exist, go to "Draft the threat model" first,
   and ask the developer before you write it.
2. List the changed files: `git diff --name-only $(git merge-base <start branch> HEAD)`,
   and the uncommitted ones (`git status --short`).
3. Find the surfaces whose `paths:` match the changed files. Read their principals,
   invariants, and sinks, and the global invariants.
   A changed file that matches no surface, but takes input (a new route, webhook,
   upload, consumer, command), is a new surface. Say so in the result.

## 2. Review
Is the Cloudflare add-on installed (`.agents/skills/security-audit/`), and is the plan's
risk high? Then follow its diff review instead: `DIFF-REVIEW.md`, with `--head WORKTREE`
for work that is not committed. Bring its findings to step 3. Otherwise, do this:

For each changed surface:
1. Follow the input from the principal to each sink in the changed code.
2. Check each invariant against the diff. Is the check still there, on every path,
   for the right resource? Look also at the other ways to the same data (list, export,
   bulk, retry), not only at the changed path.
3. A token or login: is the signature checked, with the algorithm and key from the
   server? Are expiry, issuer, and audience checked? After login, is the user allowed
   this resource, not only "logged in"?
4. Data from `Assets`: in logs, error messages, responses, or the client bundle?
5. A new dependency: run `./scripts/docs-kit/check-deps.sh`.
6. Run `./scripts/docs-kit/check-secrets.sh`.

## 3. Findings
A finding needs all of these. Without them it is not a finding:
- **Who**: the principal (from `Principals`) who can do it.
- **How**: the input they send, and the code path (file and line) to the sink.
- **Which check fails**: the invariant or the missing check.
- **Result**: what they gain or what breaks, for which asset.

Rate each finding:
- high: a control fails fully. Examples: another user's data, a login bypass, code execution.
- medium: a real failure, but with limited reach or rare conditions.
- low: a small effect.

Some controls are not in the code: a gateway, a proxy, a cloud setting. A doubt about
them is not a finding. Write it under "Needs a fact", with the question for the owners.
Skip general best-practice advice that has no path to a result.
Drop a finding that matches a `Not wanted` entry of the threat model, unless it is high.

Write the result in the plan, in "## Security review":
- the surfaces and invariants that you checked
- each finding: who, how, which check, result, rating, and the smallest fix at the place
  where the check belongs
- "Needs a fact" questions
- new surfaces or invariants to add to `docs/threat-model.md`

If there is no plan, give the same list to the developer.

## 4. After the review
- Findings in this change: propose the fixes as an update to the plan. Wait for approval.
- Findings in old code: propose a `fix-bug` task for each. Do not fix them in this change.
- New surface, principal, or asset: propose the change to `docs/threat-model.md`.
- A mistake that can happen again: propose an invariant (`G` or `I`) for it.

## Draft the threat model
When `docs/threat-model.md` does not exist, and the developer agrees:
1. With the Cloudflare add-on, follow its "Write the first version" (`THREAT-MODEL.md`).
2. Without it: copy `docs/_templates/threat-model.md`. Read the README, the build files,
   the deploy files (Dockerfile, `netlify.toml`, CI), the routes, the login and permission
   code, and the config loader. Use at most about 40 file reads.
3. Fill the sections. Mark each guess "(assumed)". Leave `Wanted`, `Not wanted`, and
   `Validation` short: only the owners know them. Ask about them.
4. Tell the developer that the draft becomes valid after an owner reads it and removes
   the "(assumed)" marks.
