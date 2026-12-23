# Changelog

## 1.17.5
- Screen sizes follow the app. `design-taste` decides them from the personas' devices
  (main size first) and proposes them for `UI_VIEWPORTS` and a new "Screen sizes" section
  in `principles.md`. `build-ui` designs for the main size first. The rubric judges only
  those sizes: a phone app gets no desktop findings. `.workflow.conf` explains the setting.
  (Existing projects: add the explanation lines by hand if you want them; the starter file
  is project-owned.)

## 1.17.4
- HTML is the default way to show a design. Directions and A/B pairs are always HTML (also
  for native apps). The final screen: HTML for web apps; a preview in the real app for a
  native app when the AI can see its real platform (Android, or a web build); otherwise
  an HTML mockup at the device size, marked "close to the app, not exact", with a
  `large-text` state for native apps.
- Mockups for tokens in code (TypeScript, Dart, Kotlin, Swift): `ui.sh mockup` adds one
  `<style data-tokens-from="...">` block for a copy of the theme values, instead of a link
  to a CSS file. `check-ui.sh` checks for that block, and allows raw colors only there.
- Fix: `check-ui.sh` stopped with no message (exit 1) on a mockup without any pixel sizes.

## 1.17.3
- Native apps (React Native, Expo): preview first, instead of HTML mockups. The AI
  builds the proposed screen as a preview in the real app (development builds only),
  with the app's own components and theme, and shows it next to the screen today on
  Expo Web (`ui.sh look`) and Android (`ui.sh android-shot`, also font scale 2.0).
  Two approvals: the plan (with the preview step), then the preview itself. After that,
  the preview moves into the real screen and is deleted. Works with any navigation:
  the AI follows the project's way (Expo Router, React Navigation, or a dev switch),
  or `.agents/custom/build-ui.md`. Revamp directions can be previews too.
- `check-ui.sh`: preview files (path with `__preview__`, or the comment
  `docs-kit:preview`) are an error on an MR/PR to a long-lived branch and a warning
  before. This check runs also without `UI_TOKENS_FILE`.
- Known limit: the revamp token check reads CSS `var(--...)` only, so it cannot tell old
  and new theme values apart in React Native code.

## 1.17.2
- Native apps in visual reports. New `ui.sh android-shot <name> [--font-scale 2.0]
  [--open <deep link>] [--serial <id>]`: a screenshot and the element list (uiautomator)
  from an Android emulator or device; the font scale goes back after the shot.
- `ui-report.cjs`: a finding can use `image` and `find` (text, accessibility label, or
  testID) instead of `page` and `selector`; the red box comes from the element list.
  `after_image` for a screenshot after a fix, `full` for a finding about the whole screen.
- `design-audit`: for React Native and Expo, Android for the real rendering (also at font
  scale 2.0) and Expo Web for fix previews (`[data-testid=...]`); a static audit only when
  neither works, and it says what it could not see.
- Rubric: native apps at the largest system font size. `build-ui`: native compare steps.
- Kept audits: `docs/ui/audits/<date>-<scope>/` with `report.html`, `findings.json`, and
  `img/` (new `docs/ui/audits/README.md`). `design-audit` copies an audit there only when
  the developer wants it, with a small plan.

## 1.17.1
- Visual UI reports. New `ui.sh report <findings.json>` (with `scripts/docs-kit/ui-report.cjs`)
  makes `report.html`: each finding with a screenshot that marks the element with a red
  box, and a preview of the fix (its CSS added in the browser; the code does not change),
  by severity. Also the questions as option A and B side by side, and what works well.
  Wide (desktop) screenshots stack, so they stay readable.
- `design-audit` writes the findings file and shows the report; the chat gets only a
  short summary. `build-ui` shows its findings left the same way. The rubric's finding
  format has `selector` and `css`.

## 1.17.0
- `design-taste` leads like a designer, for developers who are not designers: it asks
  about the users (not about design), proposes a public design system as the base,
  shows 3 directions of one screen with real data and recommends one with the reason,
  narrows with A/B pairs, writes the principles from the choices, and writes a test for
  real users. Revamp can pick its target direction the same way.
- New `ui.sh look <file.html | /app/path | URL> ...`: screenshots at each viewport, side by
  side on one page. The AI looks at its directions, mockups, and built screens.
- New `docs/ui/rubric.md`: the fixed list to judge a screen (principles, hierarchy, neat by
  default, each viewport, usability heuristics, accessibility) and a finding format with
  severity.
- New skill `design-audit` (call by name): screenshots of the running app, judged with the
  rubric, a report with the findings that matter most first, and a proposal for plans.
  Read-only.
- `build-ui`: a self-check with the rubric on the mockups and on the built screens (also
  the screens of a changed shared component), at most two rounds; a correction from the
  developer becomes a proposed rule in `principles.md`.
- Principles template: "Base design system", "Neat by default" (spacing scale, at most 5
  text sizes, one accent color, 1 px borders, alignment, contrast, one primary button),
  and the generic "AI look" as an anti-reference.
- New `docs/ui/references/`: screenshots with notes (take, do not take, why).
- New template `docs/_templates/user-test.md`: 3 to 5 tasks for real users, what to watch,
  results, and changes.
- `docs/ui/README.md`: the new first step, references, `ui.sh look`, and the three phases
  of a revamp with the `plan.sh` commands.

## 1.16.1
- "Impact" is only for what others depend on: exported functions and their behavior,
  tables, API requests and responses, events, env vars, flags, shared components and
  tokens, exported names, error codes. Local names, comments, formatting, and wording
  inside one module are not: "None: internal change".
- A parent plan's "Impact" names only the areas; each child plan has the details.
- A link that was hard to find goes to `docs/pitfalls.md` or `docs/flows/`. No file that
  maps all links (it goes stale): the code is the source, "Impact" is a snapshot.
  (Plan template, `docs/plans/README.md`, `new-feature`, `fix-bug`.)

## 1.16.0
- Plan template: "Impact" (what the change touches outside its own code, who uses it by
  kind of entry point with counts, the command for the full list, the behavior that
  changes on purpose, the tests to run again) and "### Test changes" (each existing test
  that changes, and why).
- `new-feature` and `fix-bug`: find the users of what changes (code graph, language
  server, or a search for the import path or the name of a table, event, env var, flag,
  or token), up to the entry points. A wide impact: propose child plans or a change in
  steps. Run the tests of the users too.
- Test rule: tests protect the behavior that must not change. Change a test only for a
  behavior that changes on purpose, with the reason in the plan. A test that fails for
  other behavior means the code is wrong. Never make a test weaker. Not sure: ask.
  In AGENTS.md (starter, step 5 of "Before any code change") and the skills.
- New `check-tests.sh`: deleted test files, removed test cases (by name), new skips,
  `.only` (also in new files), changed assertions with the old and new line, and updated
  snapshots or golden files, in Go, JS/TS, Python, and others. Each finding is matched with
  the plan by file and by test name. Warning only. Runs in the pre-push hook and in CI.
- `doctor.sh` checks the two new AGENTS.md lines.

## 1.15.0
- Parent and child plans for big tasks. `plan.sh new --kind parent`, then
  `plan.sh new --parent <parent file>` for each child (one MR, one session).
  - `plan.sh list` shows each parent with its children and how many are closed.
  - A parent closes only after its children. `check-plans.sh` lets a parent stay active on
    long-lived branches while its children merge, and checks that each child's parent exists.
  - The parent file never holds the children's status (computed from their `parent:` field),
    so children that run at the same time do not edit the same file.
- UI revamp children: `plan.sh new --parent docs/ui/revamp.md [--screen "<screen>"]`. The
  screen's row in `revamp.md` follows the plan: `in-progress`, then `new` (done) or `old`
  (cancelled). `plan.sh list` groups them with the screen count. `design-taste` proposes
  the phases: tokens and shared components, one pilot screen, then the other screens.
- Checkpoint: the plan template has "Progress" (done, next, decisions, rejected options,
  open questions, files touched). The AI updates it after each step and decision, and
  on signs it can see (another area of code, context more than about half full, reading
  a file again, many files read). Then it suggests a new session.
- Continue a plan: before work, the AI compares the plan, git, and the chat. When they
  disagree, it stops and shows all three with options and a recommendation, and writes
  the answer in "Progress".
- `new-feature` proposes a parent plan when a task is too big for one plan.
- Rules in `docs/plans/README.md`. AGENTS.md (starter): a "Long or big work" line.
  `doctor.sh` checks it.

## 1.14.0
- Design taste: `docs/ui/principles.md` (template `docs/_templates/design-principles.md`):
  who the UI is for, 3 to 5 principles that each say what they give up, references and
  anti-references with reasons, words and tone, hard limits, and repeated decisions.
- New skill `design-taste`: writes the principles with the developer. Mode new (an
  interview), existing (reads the UI, then asks what is on purpose), and revamp.
- Revamp: `docs/ui/revamp.md` (template `docs/_templates/revamp.md`): evidence, current
  principles marked keep/change/drop, "from → to", what users learned, old and new tokens
  files, and the screens with status `old`, `in-progress`, `new`.
- `check-ui.sh`: the files of a `new` revamp screen use only tokens of the new tokens
  file and no raw colors (error); `in-progress` screens get warnings.
- `build-ui`: a design brief first (persona and context of use, task flow in words, the
  most important thing per screen, principle IDs); 2 or 3 mockup options for a new screen
  that differ on one principle; the decision and the developer's reason in the plan;
  a repeated decision becomes a proposed principle. Revamp screens are compared with a
  screenshot of the screen today.
- `design-system`: follows the principles; a revamp gets a new tokens file next to the old.
- `ui-ux-pro-max` (add-on) gives ideas only; the principles win.
- Starter `personas.md`: each persona has a "Context of use" (device, where, how often,
  skill, limits).
- `doctor.sh`: a project with UI but no `docs/ui/principles.md` gets an optional item.

## 1.13.0
- Threat model: `docs/threat-model.md` (template `docs/_templates/threat-model.md`). It uses
  the threat model format of cloudflare/security-audit-skill, so that skill reads it too:
  principals, assets, wanted and not-wanted findings, validation, surfaces with their
  paths and invariants, and global invariants.
- New skill `security-review`: reviews the branch diff against the threat model. A finding
  must name who, how, which check fails, and the result. Read-only. Drafts the threat
  model when there is none.
- Plan template: a "Security" part (risk normal or high, surfaces, sensitive data, input,
  access check) and a "Security review" part. `new-feature` and `fix-bug` fill it, and run
  `security-review` before the MR when the risk is high.
- New `check-secrets.sh`: secrets in the added lines (or `--all`), with masked output,
  gitleaks when installed, and exceptions (`docs-kit:allow-secret`, `.secrets-allow`).
  Warning only. Runs in the pre-push hook and in CI.
- New `check-deps.sh`: known vulnerabilities, with the installed audit tool of each
  ecosystem. Tells a network error apart from a vulnerability. Warning only.
- Add-ons: new `--with-security-audit` (Cloudflare, MIT, pinned to a commit). Add-ons are
  recorded in `.docs-kit-addons`, and every update moves them to the version that the kit
  pins (also `ui-ux-pro-max`). The dry run lists add-on changes. `doctor.sh` checks them.
- The writing check, the docs audit, and the secret check skip add-on folders.
- AGENTS.md (starter): a "Security" line and a "Keeping docs current" row for the threat model.

## 1.12.2
- New `check-hotfix.sh`: hotfix commits in the production branch that the development
  branch does not have yet (code and docs). Cherry-picked commits count as present.
  - On the development branch: "merge production into development".
  - On a feature branch: marks the hotfixes that change the same files as the feature
    ("adjust the feature").
  - On an MR to production: a reminder to bring it to development after the merge.
  - Branches: `PROD_BRANCH` and `DEV_BRANCH` in `.workflow.conf`. Empty = the first that
    exists: `main`, `master` / `dev`, `development`, `staging`, `stg`. No development
    branch = no check. `--fetch` reads the branch names from the remote (CI).
  - Warning only. Runs in the pre-push hook and in CI (GitLab and GitHub).
- `new-feature`: runs `check-hotfix.sh` before the plan, and follows the hotfixes.
- `fix-bug`: a hotfix plan says how the fix reaches the development branch. After the
  merge, the AI offers to bring it over and warns about features in progress.
- `close-plan` and `plan.sh close`: a hotfix that is in production but not in development
  blocks the close. `--dev-later "<reason>"` closes it and writes the reason in the plan.

## 1.12.1
- The installer writes `.docs-kit-source`: the URL of the docs-kit repository it came from
  (without a user name or token). Commit it.
- `upgrade-docs-kit`: when this machine has no docs-kit clone, the AI asks, then clones it
  from `.docs-kit-source` to `~/docs-kit`. A developer only says "upgrade docs-kit".

## 1.12.0
- Docs size: `check-docs.sh` warns when a changed doc is over `DOC_MAX_KB` (`.workflow.conf`,
  default 8 KB, about 2,000 tokens). Warning only.
- Split rule in `docs/README.md`: one topic per file, split by what changes together.
  The AI proposes a split in the plan and waits for approval.
- Read big docs in parts: headings first, then the section (docs map, skills, starter AGENTS.md).
- Folder names by kind of doc (`runbooks/`), not broad areas (`technical/`).
- `check-writing.sh` reports only the lines changed on the branch (the default and CI).
  New files are checked whole. `--all` and file names still check whole files.
  New `--list` prints the docs it would check.
- New `audit-docs.sh`: a report (never fails) on what every AI session loads, the biggest
  docs, fast-growing docs, repeated headings, docs older than their code, empty docs, and
  old writing alerts.
- New skill `tidy-docs`: runs the audit, proposes splits and merges in a plan, waits for approval.
- `new-feature` and `fix-bug`: read code cheapest first; use a code graph (for example
  CodeGraph over MCP) or an LSP tool when the AI tool has one.
- `backfill-docs` and `tidy-docs` run only when called by name
  (`disable-model-invocation: true`, Claude Code; other tools ignore it).
- New: `.agents/custom/<skill>.md` adds to a kit skill in one project. Every kit skill reads
  it before it starts, and it wins on a conflict. docs-kit never changes the folder.
  `ai-skills.sh` marks skills with additions. `check-ai-config.sh` fails on a file there
  with no skill of that name. `check-writing.sh` checks the files.
- `install.sh --force` now also saves a kit file that was edited in the project as
  `<file>.before-docs-kit` before it overwrites it. Before, those edits were lost.
- New `doctor.sh`: checks the whole setup against the current kit, from every version:
  `AGENTS.md` lines and sections, `.workflow.conf` settings, starter files, AI tool
  settings, the CI job, the check command, and edited kit files. Each item shows its
  version and the fix. A step that an older upgrade missed shows too.
- The installer runs `doctor.sh` after an update. It replaces the per-version hints.
- New `install.sh --dry-run`: shows what an update would change, and runs the target
  version's `doctor.sh`. Changes nothing. Exit 1 when the update would stop.
- New kit files `docs/_templates/starter-AGENTS.md` and `starter-workflow.conf`: the
  current starter files in every project, so the AI can copy the exact lines.
- New skill `upgrade-docs-kit` (call by name): dry run, a plan with the changes and
  the repairs from older versions, approval, upgrade in the AI worktree, `doctor.sh` clean.
- Removed: the 1.11 forwarding hook `scripts/git-hooks/pre-push`. Clones that still use the
  old path must run `git config core.hooksPath scripts/docs-kit/git-hooks`.

## 1.11.2
- Worktrees inside the project: `WORKTREE_ROOT='.worktrees'`. `worktree.sh` adds the folder
  to `.git/info/exclude`, so `git add -A` in the project does not add the worktrees.
  The default stays `../<repo>-worktrees`.
- `check-ai-config.sh` and `check-writing.sh` skip the files of worktrees inside the project.
- `check-ai-config.sh` warns when a worktree folder inside the project is not ignored by git.
- `docs/AI.md`: how to set it up, and which tools to tell to skip the folder
  (`tsconfig.json`, ESLint, Jest, Tailwind).

## 1.11.1
- Folders of the project's own in `docs/` (runbooks, decisions, a data dictionary, ...),
  listed in the new project-owned `docs/MAP.md`. docs-kit never changes them.
- The docs map (`docs/README.md`) says where content goes that fits no kit folder:
  ask first, then add the folder to `docs/MAP.md`, with its template as `_template.md`.
- `docs/MAP.md` has a "Check writing" column. `no` makes `check-writing.sh` skip the
  folder, for text with its own style (marketing, brand).
- New standard folder `docs/product/`: PRDs (`prd/`, template `docs/_templates/prd.md`),
  `personas.md`, `roadmap.md`. The plan template has a `PRD:` line, and `new-feature`
  reads the PRD before it plans.
- The docs map says that files the app reads (page text, logos) are not docs.
- `check-ai-config.sh` fails on a folder in `docs/` that is in neither list.
- `check-writing.sh` skips `_template.md` files.
- Skills: `new-feature` proposes a folder instead of forcing content into one;
  `backfill-docs` sorts existing docs into kit folders or project folders.
- AGENTS.md (starter): `docs/product/` and `docs/MAP.md` lines, and "Keeping docs current"
  rows for PRDs, new folders, and files the app reads.
  The installer prints both for existing projects.
- README: the Makefile example is outside the numbered list, so `git apply` no longer
  warns about whitespace.

## 1.11.0
- Kit scripts moved to their own folder, `scripts/docs-kit/` (git hooks:
  `scripts/docs-kit/git-hooks`). They no longer mix with a project's own `scripts/`.
- Safe installs and updates: `.docs-kit-manifest` now has a checksum per kit file. Before it
  changes anything, `install.sh` stops on a file it did not install (yours) and on a kit
  file edited in the project. `--force` overwrites; your own files are saved as
  `<file>.before-docs-kit`. Before, the installer overwrote both without a warning.
- Kit files that a new version drops are deleted in projects (if nobody edited them).
- Automatic migration from 1.10.x and older: removes the old kit scripts from `scripts/`,
  rewrites their paths in AGENTS.md, Makefile, and other project files (shows each changed
  line), and updates this clone's `core.hooksPath`. During 1.11.x a forwarding hook at
  `scripts/git-hooks/pre-push` keeps other clones' push checks working; 1.12 removes it.
- `check-writing.sh` reads the new manifest format.

## 1.10.2
- Flow docs are for every multi-step process, not only data between services. The docs map
  (`docs/README.md`) has "When a process gets a flow doc": crosses modules, calls an external
  system, has a delayed step, or has statuses. Examples include login and password reset.
- Flow template: Steps, Failure paths, Statuses, Data mapping across steps, Rules and traps
- Rule in the docs map and the flow template: never write secrets in docs
- AGENTS.md (starter, examples) and the skills `new-feature`, `fix-bug`, `backfill-docs`
  use the new wording. The installer prints the two AGENTS.md lines to change.

## 1.10.1
- `check-writing.sh` checks only the docs changed on the branch (CI default).
  `--all` checks every doc, `--kit` adds the kit-owned files, or give files by hand.
  Old docs no longer fail an MR that does not touch them.
- Kit-owned files are skipped in projects. `install.sh` writes `.docs-kit-manifest`
  (the list of kit-owned files); commit it. The kit checks its own files in its repo
  (`.github/workflows/kit.yml`: installs into a test project, runs the checks with Vale).
- `WRITING_SKIP` in `.workflow.conf`: docs this project does not check (for example a
  PRD copied from another tool)
- Passive-voice rule: "is done", "is finished", "is merged", "is closed" are states, not
  warnings
- Kit texts rewritten where real Vale found long sentences and passives
- CI: the writing job fetches full history (GitLab: installs git in the Vale image)

## 1.10.0
- New `scripts/code-map.sh`: a read-only map of an existing codebase (areas, HTTP routes,
  gRPC, Next.js pages and API routes, server actions, jobs, messaging, outgoing hosts and
  env vars, migrations, contracts, docs, tests and test names, warning comments, and git:
  branch prefixes, merge targets, cherry-picks, commit styles, reverts, hot files).
  `--path <area>` maps one area. Tests are left out of entry points and calls.
- Skill `backfill-docs` rewritten: survey with the code map, batches (foundations first,
  then one area each), each batch a normal task (plan, approval, worktree, MR), evidence
  comments for every claim, git history and tasks for the why, "infer, then confirm"
  for rules that checks enforce, `docs/backfill.md` tracker (template in `docs/_templates/`)
- The skill uses an LSP or code graph tool when present (README: optional tools)
- Installer: prints the AGENTS.md line that 1.9.1 added (it did not before)

## 1.9.1
- Fix: the AI could push a branch and open an MR while its code was still uncommitted
  in its worktree. The skills never said to commit the code, and some tools run each
  command in the first folder again, so `git push` ran from the developer's folder.
- Skills `new-feature`, `fix-bug`: commit in the worktree after each working step;
  run git as `git -C <worktree path>`, scripts as `cd <worktree path> && ./scripts/...`
- Skill `close-plan`: commit everything first, check `git status` and the commit list,
  push from the branch's folder
- `plan.sh close` refuses while changes other than the plan are not committed
- New `scripts/check-push.sh`, run by the pre-push hook: stops a push while the branch
  has uncommitted changes in any worktree
- AGENTS.md: "run git as `git -C <worktree path>`; never push uncommitted changes"

## 1.9.0
- GitHub support. `install.sh --host gitlab|github` (default: the host of a past install,
  else the `origin` remote, else GitLab) installs one set of host files:
  GitLab CI job + MR template, or GitHub Actions workflow + PR template
- Host-only files moved from `kit/` to `hosts/gitlab/` and `hosts/github/`
- Check scripts read GitHub PR variables (GITHUB_HEAD_REF, GITHUB_BASE_REF) as well as
  GitLab MR variables, and work on the detached checkout that GitHub Actions uses
- MR/PR templates: Plan and UI sections

## 1.8.0
- UI work for projects with a frontend (built for Next.js + React; works for any web stack):
  design system as code (tokens file + `docs/ui/design-system.md`), HTML mockups that
  link the same tokens and name the React components, and a side-by-side comparison
- New skills: `design-system` (from app code, Figma variables, HTML designs, or a proposal;
  developer approves) and `build-ui` (mockups in the plan → build → compare)
- `scripts/ui.sh` (scan, preview, mockup, shots) and `scripts/check-ui.sh` (mockups link
  the tokens and have no raw colors; new app code lines have no raw colors)
- Plans: a "Design" section; mockups live in a folder next to the plan and move with it
  (`plan.sh close`, `worktree.sh new`)
- `.workflow.conf`: UI_TOKENS_FILE, UI_SRC, UI_DEV_URL, UI_VIEWPORTS, UI_PLAYWRIGHT_ARGS
- `install.sh --with-ui-ux-pro-max`: optional third-party skill, pinned to upstream v2.11.0
- `.ui-shots/` added to `.gitignore`

## 1.7.0
- `scripts/worktree.sh` (new, list, remove): the AI works in its own git worktree,
  `../<repo>-worktrees/ai-<task>-<name>`, so the developer can work at the same time.
  Developer worktrees use the prefix `dev-`
- New AI worktrees: start from the remote start branch, get the approved plan as the
  first commit, are locked with the reason "AI: <task> <title>" (shown by `git worktree list`),
  copy the files in `.worktreeinclude`, and run `WORKTREE_SETUP`
- `remove` only after the developer confirms (skill `close-plan` step 6); refuses while
  there are uncommitted changes or an active plan; the branch stays
- `.workflow.conf`: WORKTREE_ROOT, WORKTREE_SETUP. Starter `.worktreeinclude`

## 1.6.0
- Plan files: `docs/plans/<UTC yyyymmdd-hhmm>-<task>-<name>.md` (unique, sortable)
  with status draft → approved → in-progress → done/cancelled
- `scripts/plan.sh` (new, status, close, list) so every plan has the same name form
- New skill `close-plan`: after the developer says done, checks docs, writes the
  Result, moves the plan to `docs/plans/archive/`
- `scripts/check-plans.sh` (CI): MR to a long-lived branch fails while a plan is active
- `new-feature`, `fix-bug`: continue an existing plan, draft on "save the plan",
  approved plan is the first commit, changes logged, close before the MR
- AGENTS.md: plan lines, and "docs/plans/archive/ is history"
- check-docs ignores plan files (a plan is not a doc update); check-writing skips plans

## 1.5.0
- Two-way: `new-feature` and `fix-bug` have a Clarify step (max 3 questions, each
  with a suggested answer) and an Options part in the plan when there is a real choice
- New skill `what-can-you-do`: lists this project's tasks with example requests,
  how a task goes, and the key rules
- `scripts/ai-skills.sh`: lists every skill (kit + project) for humans and the AI
- `docs/AI.md`: guide for developers: how a task goes, how to answer a plan
- AGENTS.md: new "## Talking with the developer" section

## 1.4.0
- Plan first: AGENTS.md "Before any code change" now says send a plan, STOP, wait
  for approval; defines what counts as approval; approval covers only the plan
- Skills `new-feature` and `fix-bug` restructured: investigate read-only → plan →
  STOP → branch → build. `fix-bug` no longer writes a test before approval
- Project-owned tool locks: `.claude/settings.json` (defaultMode plan),
  `.codex/config.toml` (read-only sandbox). Installer warns if existing files lack them
- check-ai-config.sh fails if AGENTS.md has no plan-first rule

## 1.3.1
- Starter AGENTS.md: new "## Before any code change" section (always read) that
  points to docs/WORKFLOW.md. Removed the weaker "open only when needed" pointer.
- Starter AGENTS.md: "how the team works" row: update WORKFLOW.md and .workflow.conf together
- check-ai-config.sh: fails if that section is missing, and if any AGENTS.md names
  a file path that does not exist
- examples: full AGENTS.md for project-a and project-b (replaces AGENTS.md.snippet)

## 1.3.0
- `check-workflow.sh` now checks the start branch (no commits leaked from another
  long-lived branch), the MR target, and `git cherry-pick -x` on cherry-pick branches
- `.workflow.conf`: `LONG_LIVED_BRANCHES`, `BRANCH_RULES`, `CHERRY_PICK_BRANCH`
- `scripts/git-hooks/pre-push`: runs the branch check before every push
- Skills: pick the start branch from WORKFLOW.md, check it before writing code,
  do "After the MR is merged" steps
- `WORKFLOW.md` template: Branches, Which branch, Tests, After the MR is merged
- `examples/project-a` (main + cherry-pick to staging) and `examples/project-b`
  (everything from staging, Testcontainers instead of mocks)

## 1.2.0
- Project-owned `docs/WORKFLOW.md`: each project's own steps for features, bug fixes, hotfixes
- Project-owned `.workflow.conf` + kit `scripts/check-workflow.sh`: branch and commit name rules
- New kit skill `fix-bug`. `new-feature` and `fix-bug` read WORKFLOW.md first; WORKFLOW.md wins

## 1.1.0
- `docs/WRITING.md`: writing rules based on ASD-STE100 Simplified Technical English
- Vale config: kit style `STELite`, project style `ProjectTerms` (approved terms)
- `scripts/check-writing.sh` and a `docs-writing` CI job
- Skills `new-feature` and `backfill-docs` now follow WRITING.md
- Upgrading from 1.0.0: the installer prints the line to add to AGENTS.md

## 1.0.0
- Docs index and templates (integration, flow)
- Skills: new-feature, backfill-docs
- check-docs.sh driven by per-project `.docs-map`
- check-ai-config.sh (one AGENTS.md, one skills folder for every AI tool)
- MR template and GitLab CI job
