---
name: upgrade-docs-kit
description: Use when the developer asks to upgrade, update, or repair docs-kit in this project ("upgrade docs-kit to v1.13.0", "fix the docs-kit setup"). Shows what changes with a dry run, also finds parts that older upgrades missed, and changes nothing before approval.
disable-model-invocation: true
---

# Upgrade docs-kit: dry run → plan → approval → upgrade → repair

Project additions: if `.agents/custom/upgrade-docs-kit.md` exists, read it before you start.
Its steps add to this skill. If it and this skill disagree, the custom file wins.

Work read-only until the developer approves the plan.
The upgrade also repairs the setup: `doctor.sh` lists every part that the project
misses, from any version, not only the newest one.

## 1. Find the kit
1. The current version is in `.docs-kit-version`. The kit's repository URL is in
   `.docs-kit-source` (if it is missing, ask the developer for the URL).
2. Find the developer's docs-kit clone. Try `~/docs-kit` first. It is the right clone if
   `git -C ~/docs-kit remote get-url origin` shows the same repository.
   If you find none, ask the developer where it is.
3. No clone on this machine? Ask: "Clone docs-kit from <URL> to ~/docs-kit?"
   After a yes, run `git clone <URL> ~/docs-kit`. If the clone fails (no access to the
   repository), tell the developer and stop.
4. Read the target version: the developer's version, or the newest tag
   (`git -C <kit> fetch --tags`. Next, `git -C <kit> tag --sort=-v:refname | head -1`).
   Ask before you check out a tag in the kit clone: `git -C <kit> checkout v<version>`.

## 2. Look (read-only)
1. Read `<kit>/CHANGELOG.md` from the current version up to the target.
2. Run `<kit>/install.sh . --dry-run`. It lists the kit files to add, change, and
   remove, the project files to add, and runs the target version's `doctor.sh`.
3. For each ✗ "kit file edited here": read the change (`git log -p -- <file>`, or
   compare with `<kit>/kit/<file>`). Decide where it goes:
   - an addition to a kit skill → `.agents/custom/<skill>.md`
   - a project rule → `AGENTS.md` or `docs/WORKFLOW.md`
   - a setting → `.workflow.conf`
   - a fix that all projects need → tell the developer to ask for it in the docs-kit repo
4. For each ✗ "yours, not the kit's": ask the developer to rename or move it.

## 3. Plan
Create the plan with `./scripts/docs-kit/plan.sh new`. Put in it:
- **Changes**: what is new for the team, in plain words, from the CHANGELOG. Short.
- **Kit files**: the counts of added, changed, and removed files.
- **Edited kit files**: each one, and where its change moves.
- **Repairs**: every ✗ of the doctor, with the version it is from. Say which are from
  older versions ("missed in an earlier upgrade").
- **AGENTS.md and .workflow.conf**: the exact lines to add.
- **After the merge**: what other developers do (for example one `git config` command).

STOP. Send the plan and wait for approval.

## 4. Upgrade (after approval, in the AI worktree)
Follow the normal steps in `AGENTS.md`: the AI worktree, commit as you go.
1. Move each edited kit file's change to its new place.
   Then restore the kit file: `git -C <worktree> checkout <the commit before the edit> -- <file>`,
   or run the installer with `--force` (it saves the edit as `<file>.before-docs-kit`;
   delete that copy after the move).
2. Run `<kit>/install.sh <worktree path>`.
3. Fix each ✗ of the doctor. Copy the lines from `docs/_templates/starter-AGENTS.md` and
   `docs/_templates/starter-workflow.conf`. Keep this project's own text: add lines, and
   change existing text only where the plan says.
4. Run `./scripts/docs-kit/doctor.sh` in the worktree until it shows no ✗.
   Explain any – item that the plan leaves open.
5. Run the project's check command. Commit. Push and open the MR (`docs/WORKFLOW.md`).

## 5. Report
- The version before and after, and the repairs from older versions.
- The – items left open, and why.
- What each developer runs after the merge.
