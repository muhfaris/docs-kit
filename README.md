# docs-kit

The same docs format and AI setup in every project, with updates that reach
every project later. It works with any AI coding tool that reads `AGENTS.md`
(Claude Code, Codex, Cursor, Copilot, Gemini CLI, and others), and with no AI at all.
It works on GitLab and on GitHub.

What a project gets:
- One rules file for every AI tool (`AGENTS.md`), with a docs map the AI follows.
- Docs in fixed places: business rules, flows, integrations, contracts, pitfalls.
- A plan-first way of working: the AI asks, plans, waits for approval, then builds.
- Plans saved as files, so a plan is not lost when a chat ends.
- The AI works in its own folder (a git worktree), so developers can work at the same time.
- For apps with a UI: a design system as code, HTML mockups that use it, and a side-by-side
  comparison of mockup and app (built for Next.js + React; works for any web stack).
- Checks in CI and before push: docs updated with code, branch rules, writing style, plans closed,
  UI on the design system.

## Install

```bash
# Once: get the kit. Use a release tag, so every project installs the same version.
git clone --branch v1.11.1 https://github.com/muhfaris/docs-kit.git ~/docs-kit

# In a project (new or existing): run it from the project's root folder.
cd ~/code/order-service
~/docs-kit/install.sh . --name "Order Service" \
  --desc "Takes customer orders and hands them to shipment-service." \
  --check "make check"
```

### What the install command means
| Part | Meaning |
|---|---|
| `~/docs-kit/install.sh` | The installer, in the folder where you cloned docs-kit. |
| `.` | Where to install. `.` is the current folder. You can give a path, for example `~/code/order-service`. |
| `--name "Order Service"` | The project name. It becomes the title of `AGENTS.md`. Default: the folder name. |
| `--desc "..."` | One or two lines about what the project does. The AI reads it first. Default: a placeholder that you fill in by hand. |
| `--check "make check"` | The one command that runs every check. `AGENTS.md` tells the AI to run it before it says it is done. Default: `make check`. |
| `--host gitlab` or `--host github` | Optional. Which CI and MR/PR template to install. Default: the host of a past install, else the `origin` remote (github → GitHub), else GitLab. |
| `--force` | Optional. Overwrites files that block the install (see "Safe installs and updates"). Each one is saved first as `<file>.before-docs-kit`. |
| `--dry-run` | Optional. Shows what an install or update would change, and what the project misses (`doctor.sh`). Changes nothing. |
| `--with-ui-ux-pro-max` | Optional. Adds the third-party skill ui-ux-pro-max (MIT), pinned to upstream v2.11.0. Useful for a new app with no design yet. Needs `python3`. Its instructions are large (about 47 KB). |
| `--with-security-audit` | Optional. Adds Cloudflare's security-audit skill (MIT), pinned to one commit: full audits, diff reviews, and threat model drafts. The `security-review` skill uses it for high-risk changes. Needs Node.js 18+ and git. Every update keeps add-ons at the pinned version (`.docs-kit-addons`). |
| `\` at a line end | Shell syntax: the command continues on the next line. |

The three options only fill the starter `AGENTS.md`, and only on the first
install. `AGENTS.md` is project-owned, so a later install does not change it.
To change the name, the description, or the check command later, edit `AGENTS.md`.

### After the first install
1. **Make the check command.** The kit does not create it. It must run the
   project's own checks and the kit scripts (see the `Makefile` example below).
   If the project uses another command (`npm run check`, `./gradlew check`),
   give it with `--check`, or edit `AGENTS.md`.

```makefile
check: lint test
	./scripts/docs-kit/check-ai-config.sh
	./scripts/docs-kit/check-docs.sh
	./scripts/docs-kit/check-writing.sh
	./scripts/docs-kit/check-workflow.sh
	./scripts/docs-kit/check-plans.sh
	./scripts/docs-kit/check-ui.sh
```

2. **Turn on the CI checks.**
   - GitLab: add the job to `.gitlab-ci.yml`:
     ```yaml
     include:
       - local: .gitlab/ci/docs-kit.yml
     ```
   - GitHub: `.github/workflows/docs-kit.yml` runs on every pull request.
     Make its checks required (Settings → Branches, or Rules).
3. **Write the project's rules**: `docs/WORKFLOW.md` (branches, tests, steps)
   and the same branch rules in `.workflow.conf`. See `examples/`.
4. **Fill `AGENTS.md`** ("Rules (whole project)") and `.docs-map` (which code needs which doc).
5. **Existing code?** Ask the AI: "backfill the docs" (skill `backfill-docs`).
   It maps the code with `./scripts/docs-kit/code-map.sh`, proposes batches (foundations
   first, then one area at a time), and writes each batch as a normal task: plan,
   approval, worktree, MR. Every claim gets its source (file and line, commit, or
   task); every unknown reason gets a TODO. `docs/backfill.md` tracks the batches.
   **App with a UI?** Set the `UI_*` settings in `.workflow.conf`, add Playwright
   (`npm i -D @playwright/test`), then ask the AI: "create the design system"
   (skill `design-system`). See `docs/ui/README.md`.
6. **Each developer, once per clone**, turns on the push checks (uncommitted work, branch rules):
   ```bash
   git config core.hooksPath scripts/docs-kit/git-hooks
   ```
7. Commit.

### Update a project
Ask the AI: "upgrade docs-kit to v1.12.0" (skill `upgrade-docs-kit`, call it by name:
`/upgrade-docs-kit` in Claude Code). It runs a dry run, sends a plan, and upgrades after
your approval. If the machine has no docs-kit clone, it asks, then clones the repository
named in `.docs-kit-source`. The first time, from a version without this skill, say:
"upgrade docs-kit to v1.12.0, follow `kit/.agents/skills/upgrade-docs-kit/SKILL.md` in `~/docs-kit`".

By hand:
```bash
git -C ~/docs-kit fetch --tags && git -C ~/docs-kit checkout v1.12.0   # the new release tag
~/docs-kit/install.sh . --dry-run    # what would change; changes nothing
~/docs-kit/install.sh .
./scripts/docs-kit/doctor.sh         # what the project still misses
```
Or follow `main` (newest, not yet released): `git -C ~/docs-kit checkout main && git -C ~/docs-kit pull`.
The installer lists each kit file it adds (`+`) or changes (`~`), and each
project file it keeps (`=`). `.docs-kit-version` records the installed version.

**Missed steps from older upgrades.** After an update, the installer runs `doctor.sh`. It
checks the whole setup against the current kit, not only the newest version: `AGENTS.md`
lines and sections, `.workflow.conf` settings, starter files, AI tool settings, the CI job,
and kit files that were edited. Each item shows the version it is from, and the fix.
The exact lines to copy are in `docs/_templates/starter-AGENTS.md` and
`docs/_templates/starter-workflow.conf`. The installer keeps both current.

### Safe installs and updates
The kit's scripts live in their own folder, `scripts/docs-kit/`, so they never mix
with the project's own scripts in `scripts/`.

`.docs-kit-manifest` lists every kit-owned file with its checksum. Commit it.
Before it changes anything, the installer checks every file it would write:

| Situation | What the installer does |
|---|---|
| A file at that path exists, and docs-kit did not install it (it is yours) | Stops, lists the files, changes nothing. Move or rename yours, or use `--force`. |
| A kit file was edited in the project | Stops, lists the files, changes nothing. Put project changes in project-owned files, or use `--force`. |
| A kit file is not part of the new version | Deletes it if nobody edited it; else keeps it and tells you. |

**From 1.10.x or older** (kit scripts directly in `scripts/`), the installer migrates
the project automatically:
1. It removes the old kit scripts from `scripts/` (only the kit's own files; yours stay).
2. It changes the paths in `AGENTS.md`, `CLAUDE.md`, `README.md`, `Makefile`, `justfile`,
   `Taskfile.yml`, `package.json`, `.pre-commit-config.yaml`, `.gitlab-ci.yml`,
   `.workflow.conf`, and `docs/WORKFLOW.md`, and shows each changed line.
3. It points this clone's git hooks to `scripts/docs-kit/git-hooks`.
4. Other clones still use the old hook path. Each developer runs once:
   `git config core.hooksPath scripts/docs-kit/git-hooks`.
   (During 1.11.x a forwarding hook in `scripts/git-hooks/` did this; 1.12.0 removes it.)
Check the changes with `git diff`, then commit them.

## Kit-owned and project-owned files

| | Kit-owned (`kit/`) | Project-owned (`starter/`) |
|---|---|---|
| Same in every project? | Yes | No: each project fills its own |
| On update | Replaced with the new version | Never touched |
| Edit it in a project? | No. Change the kit and install again. | Yes |

**Kit-owned:**
- Docs: `docs/README.md` (docs map), `docs/AI.md` (guide for developers),
  `docs/WRITING.md` (writing rules, from ASD-STE100), `docs/plans/README.md`,
  `docs/ui/README.md` (UI work), `docs/_templates/` (integration, flow, plan,
  design-system, mockup, backfill)
- Skills in `.agents/skills/`: `new-feature`, `fix-bug`, `close-plan`,
  `backfill-docs`, `what-can-you-do`, `design-system`, `build-ui`, `tidy-docs`, `upgrade-docs-kit`, `security-review`, `design-taste`
- Reference copies of the starter files: `docs/_templates/starter-AGENTS.md`,
  `docs/_templates/starter-workflow.conf` (for `doctor.sh` and the AI; never loaded as rules)
- Scripts in `scripts/docs-kit/`: `check-ai-config.sh`, `check-docs.sh`,
  `check-writing.sh`, `check-workflow.sh`, `check-plans.sh`, `plan.sh`,
  `worktree.sh`, `ai-skills.sh`, `ui.sh`, `check-ui.sh`, `check-push.sh`, `code-map.sh`, `audit-docs.sh`, `doctor.sh`, `check-hotfix.sh`, `check-secrets.sh`, `check-deps.sh`, `check-tests.sh`,
  `git-hooks/pre-push`
- Writing lint: `.vale.ini`, `.vale/styles/STELite/`
- Git host (one set, see `--host`):
  GitLab: `.gitlab/ci/docs-kit.yml`, `.gitlab/merge_request_templates/Default.md`;
  GitHub: `.github/workflows/docs-kit.yml`, `.github/pull_request_template.md`

**Project-owned (created only if missing):**
- `AGENTS.md`, `docs/WORKFLOW.md`, `docs/domain.md`, `docs/glossary.md`, `docs/pitfalls.md`,
  `docs/MAP.md` (this project's own docs folders)
- Product docs: `docs/product/README.md`, `personas.md`, `roadmap.md` (PRDs go in
  `docs/product/prd/`, from the kit template `docs/_templates/prd.md`)
- `.docs-map`, `.workflow.conf` (with `WRITING_SKIP`, docs not to check), `.worktreeinclude`,
  `.vale/styles/ProjectTerms/Terms.yml`
- AI tool settings: `.claude/settings.json` (plan mode), `.codex/config.toml` (read-only start)
- `.agents/custom/README.md`: additions to kit skills go in this folder

**Also created:** `.docs-kit-manifest` (the list of kit-owned files; commit it),
`.docs-kit-version`, `.docs-kit-source` (the kit's repository URL, for the upgrade skill; commit it), `docs/flows/`, `docs/integrations/`, `contracts/`,
`docs/plans/archive/`, `docs/product/prd/`, the skills links `.claude/skills`, `.github/skills`,
`.codex/skills` (all point to `.agents/skills`), and `.gemini/settings.json`.

## Project-specific rules
The kit gives the mechanism. The project gives the settings.

| Need | Kit-owned (same) | Project-owned (different) |
|---|---|---|
| Which code needs which doc | `check-docs.sh` | `.docs-map` |
| Approved words | `STELite` style | `ProjectTerms/Terms.yml` |
| How to start work | `new-feature`, `fix-bug` skills | `docs/WORKFLOW.md` (wins over the skills) |
| Start branch, MR target, cherry-pick, branch and commit names | `check-workflow.sh`, `git-hooks/pre-push` | `.workflow.conf` |
| Test style (for example no mocks) | — | `docs/WORKFLOW.md` "Tests" + a lint rule in the project's linter config |
| AI asks before it edits | plan-first steps in `new-feature`, `fix-bug` | `AGENTS.md` rule, `.claude/settings.json`, `.codex/config.toml` |
| Plans kept across chats | `plan.sh`, `close-plan` skill, `check-plans.sh` | the plan files themselves |
| Big tasks and long sessions | parent and child plans (`plan.sh new --kind parent` / `--parent`), "Progress" checkpoints, the resume check (`docs/plans/README.md`) | the parent plan's phases and children |
| AI and developer work at the same time | `worktree.sh` (`ai-` and `dev-` folders, next to the project or in `.worktrees/`) | `.worktreeinclude`, `WORKTREE_*` in `.workflow.conf` |
| UI looks the same as the rest of the app | `design-system`, `build-ui` skills, `ui.sh`, `check-ui.sh` | the tokens file, `docs/ui/design-system.md`, `UI_*` in `.workflow.conf` |
| Developer sees what the AI can do | `what-can-you-do` skill, `docs/AI.md`, `ai-skills.sh` | its own skills appear in the list |
| A procedure only this project has | — | a new skill in `.agents/skills/` with a name the kit does not use |
| A kit skill that works a bit differently here | the kit skill reads its addition first | `.agents/custom/<skill>.md` (wins on a conflict) |

Do not edit a kit-owned file in a project. The installer stops on it (see "Safe installs and updates").
To change a kit skill for one project, write `.agents/custom/<skill>.md`. For example,
`.agents/custom/new-feature.md` with "A new feature gets a feature flag, off by default".
Personal preferences of one developer go in that AI tool's file in the home folder
(`~/.claude/CLAUDE.md`, `~/.codex/AGENTS.md`, `~/.gemini/GEMINI.md`), not in the project.

### What the docs cover
| Kind of doc | Where |
|---|---|
| Security: who can attack, what to protect, rules that must hold | `docs/threat-model.md` |
| Logic: processes, APIs, data shapes, traps | `docs/flows/`, `docs/integrations/`, `contracts/`, `docs/pitfalls.md` |
| Business rules and why | `docs/domain.md`, `docs/glossary.md` |
| Product: PRDs, personas, roadmap | `docs/product/` |
| UI: principles (taste), design system, mockups, revamp | `docs/ui/` |
| Anything else (marketing, brand, runbooks, decisions) | your own folder, listed in `docs/MAP.md` |
| Files the app reads (page text, logos) | the app's folder, not `docs/` |

### Your own docs folders
Content that fits no kit folder (marketing, brand, runbooks, decisions, a data dictionary)
goes in a folder of the project's own, for example `docs/runbooks/`. List each one in
`docs/MAP.md` with what goes in it, its template (`docs/<folder>/_template.md`), and
"Check writing": `no` for text with its own style (marketing, brand), so
`check-writing.sh` skips it.
docs-kit never changes these folders or `docs/MAP.md`. The AI asks before it adds a
folder, and `check-ai-config.sh` fails on a folder in `docs/` that no list mentions.
If a later kit version wants to put a file inside one of your folders, the installer
stops and changes nothing; `--force` does not override this.

## Daily use
The guide for developers is `docs/AI.md` in each project. In short:

| Do | Command or request |
|---|---|
| See what the AI can do here | Ask the AI "What can you do here?", or run `./scripts/docs-kit/ai-skills.sh` |
| Start a task | Give the task and the task ID. The AI asks, sends a plan, and waits. |
| Approve a plan | "go", "ok", "lanjut" |
| Keep a plan for later | "save the plan" |
| Continue another day | "continue the plan for CU-86abc123" |
| See open plans | `./scripts/docs-kit/plan.sh list` |
| See who works where | `./scripts/docs-kit/worktree.sh list` (or `git worktree list -v`) |
| Make the design system (UI apps, once) | "create the design system from the app code" (or from a Figma link, or HTML files) |
| Build a screen | Give the task. The AI adds mockups to the plan; you approve them with the plan. |
| Compare a screen with its mockup | `./scripts/docs-kit/ui.sh shots <mockup> <app path>`, then open the `compare.html` it prints |
| Finish | "done". The AI closes the plan, then asks before it removes its worktree. |

## Optional: code analysis tools
The AI reads code with search, file reads, and git, which works in every tool.
`./scripts/docs-kit/code-map.sh` gives it a cheap map first. For large codebases, two kinds
of tools trace calls more exactly. The `new-feature`, `fix-bug`, and `backfill-docs` skills
use them when your AI tool has them (the tool is in the AI's tool list):
- **A language server (LSP)**: go to definition, find references. For example
  `gopls` and the TypeScript language server, with your AI tool's LSP plugin.
- **A code graph**: a pre-built index of symbols and calls, served over MCP, for
  example CodeGraph (github.com/colbymchenry/codegraph). Its installer changes your
  AI tools' settings, and the index must stay fresh. Not installed by docs-kit.

No tool finds the *why* of a rule: that comes from commits, MRs, and tasks.

## Checks

| Script | Checks | Runs in |
|---|---|---|
| `check-ai-config.sh` | One `AGENTS.md`, skills links, `AGENTS.md` length, plan-first rule, no broken file paths in any `AGENTS.md` | check command, CI |
| `check-docs.sh` | Code in `.docs-map` changed, so its doc changed too. Plan files do not count. Warns about a changed doc over `DOC_MAX_KB` (default 8 KB). | check command, CI |
| `check-writing.sh` | `docs/WRITING.md` rules, with Vale, on the lines changed on the branch (`--all`: every doc). Skips folders with "Check writing: no" in `docs/MAP.md`. Skips kit-owned files and `WRITING_SKIP`. Skips when Vale is not installed; CI runs it. | check command, CI |
| `check-workflow.sh` | Start branch, MR target, branch and commit names, `cherry-pick -x` | check command, CI, before push |
| `check-push.sh` | The pushed branch has no uncommitted changes in any worktree (CI cannot see those) | before push |
| `check-plans.sh` | Plan names and statuses. An MR to a long-lived branch fails while a plan is active. | check command, CI |
| `check-hotfix.sh` | Hotfixes in the production branch (`main`/`master`) that the development branch (`dev`/`development`/`staging`/`stg`) does not have yet. On a feature branch it marks the hotfixes that change the same files ("adjust the feature"). An MR to production gets a reminder to bring it to development. Cherry-picks count as present. Warning only. | before push, CI |
| `check-secrets.sh` | Keys, tokens, and passwords in the lines added on the branch (or `--all`). Masks the values in its output. Uses gitleaks too, if installed. Exceptions: `docs-kit:allow-secret` on the line, or `.secrets-allow`. Warning only (`--strict` fails). | before push, CI |
| `check-tests.sh` | Changes to existing tests on the branch: deleted files, removed test cases, new skips and `.only`, changed assertions (old and new line), updated snapshots. Each one is matched, by file and test name, with "### Test changes" in the plan. Warning only (`--strict` fails). | before push, CI |
| `check-deps.sh` | Known vulnerabilities in dependencies, with the audit tool of each ecosystem that is installed (govulncheck, npm/pnpm/yarn audit, pip-audit, cargo audit, bundle-audit, composer audit). Warning only. | when dependencies change, before a release |
| `doctor.sh` | Report: every part of the docs-kit setup that the project misses, from any version, with the fix. Fails (exit 1) only on missing parts. | after an update, on demand |
| `audit-docs.sh` | Report only, never fails: what every session loads, the biggest docs, fast-growing docs, repeated headings, docs older than their code, empty docs, old writing alerts. The `tidy-docs` skill acts on it. | on demand |
| `check-ui.sh` | Mockups link the tokens file and have no raw colors. New lines of app code have no raw colors. Skips projects without UI. | check command, CI |

## Examples
`examples/` has two projects with different rules, built on the same kit:
- `project-a`: work starts from `main`, reaches `staging` by cherry-pick.
- `project-b`: work starts from `staging`; tests use Testcontainers, and mocks fail the lint.

`examples/README.md` also has questions to test that your AI tool understands the rules.

## Requirements
- `bash` and `git` (tested with git 2.43).
- Vale, for `check-writing.sh` (optional on a laptop; the CI job uses the Vale image).
- For UI apps: Node.js, Playwright in the project, and a browser (or `UI_PLAYWRIGHT_ARGS='--channel chrome'`).
- GitLab or GitHub for the CI checks and the MR/PR template. The rest works with any git host.
  "MR" in the docs means a merge request on GitLab or a pull request on GitHub.

## Changing the kit
1. Edit files under `kit/` (or `starter/`; that only reaches new projects).
   Files for one git host only go under `hosts/gitlab/` or `hosts/github/`.
2. Bump `VERSION`. Write what changed in `CHANGELOG.md`.
3. If a project-owned file needs a change, add a hint to `install.sh` so the
   installer tells existing projects what to add. To remove a kit file, delete it
   from `kit/`: the installer deletes it in projects (if nobody edited it there).
4. Merge, then tag the release with the same version, for example `git tag v1.11.1 && git push --tags`.
   `.github/workflows/kit.yml` checks every push: script syntax, an install into a test
   project, and the writing rules on all kit files with Vale.
   Projects get the change on their next `install.sh` run.

## License
Apache License 2.0 (see `LICENSE`).
The optional skill ui-ux-pro-max is not part of this repository. `install.sh --with-ui-ux-pro-max`
downloads it from its own repository (MIT license, Next Level Builder) into the project.
