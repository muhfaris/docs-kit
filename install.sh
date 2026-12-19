#!/usr/bin/env bash
# docs-kit installer / updater.
#
#   Install into a new project:
#     ./install.sh <project-dir> --name "Order Service" --desc "Takes orders..." --check "make check"
#   Update a project that already has the kit (after pulling a newer docs-kit):
#     ./install.sh <project-dir>
#
# Two kinds of files:
#   kit/      KIT-OWNED. Same in every project. Replaced on every run.
#             (docs index, templates, skills, check scripts, MR template, CI job)
#   starter/  PROJECT-OWNED. Copied only if missing. Never overwritten.
#             (AGENTS.md, domain.md, glossary.md, pitfalls.md, .docs-map)
set -euo pipefail

KIT_DIR="$(cd "$(dirname "$0")" && pwd)"
TARGET="${1:?usage: install.sh <project-dir> [--name N] [--desc D] [--check CMD] [--host gitlab|github] [--with-ui-ux-pro-max]}"
TARGET="$(cd "$TARGET" && pwd)"
shift
NAME="$(basename "$TARGET")"; DESC="<What this service does, in 2 lines.>"; CHECK="make check"; UUPM=0; HOST=""
while [ $# -gt 0 ]; do
  case "$1" in
    --name)  NAME="$2";  shift 2 ;;
    --desc)  DESC="$2";  shift 2 ;;
    --check) CHECK="$2"; shift 2 ;;
    --with-ui-ux-pro-max) UUPM=1; shift ;;
    --host) HOST="$2"; shift 2 ;;
    *) echo "unknown option $1"; exit 1 ;;
  esac
done

VERSION="$(cat "$KIT_DIR/VERSION")"
OLD="$(cat "$TARGET/.docs-kit-version" 2>/dev/null || echo none)"
# Git host: --host, else the files a past install left, else the git remote, else gitlab.
if [ -z "$HOST" ]; then
  if [ -f "$TARGET/.github/workflows/docs-kit.yml" ]; then HOST=github
  elif [ -f "$TARGET/.gitlab/ci/docs-kit.yml" ]; then HOST=gitlab
  else
    remote_url=$(git -C "$TARGET" remote get-url origin 2>/dev/null || true)
    case "$remote_url" in *github*) HOST=github ;; *) HOST=gitlab ;; esac
  fi
fi
case "$HOST" in gitlab|github) ;; *) echo "--host is gitlab or github"; exit 1 ;; esac
echo "docs-kit $OLD → $VERSION in $TARGET (host: $HOST)"

# 1. Kit-owned files: always replace, report what changed.
copy_kit() {
  cd "$1"
  find . -type f | sort | while read -r f; do
    echo "${f#./}" >> "$TARGET/.docs-kit-manifest.tmp"
    dest="$TARGET/${f#./}"
    mkdir -p "$(dirname "$dest")"
    if [ ! -f "$dest" ]; then
      echo "  + $f"
    elif ! cmp -s "$f" "$dest"; then
      echo "  ~ $f (updated)"
    fi
    cp "$f" "$dest"
  done
}
rm -f "$TARGET/.docs-kit-manifest.tmp"
copy_kit "$KIT_DIR/kit"
copy_kit "$KIT_DIR/hosts/$HOST"
# The list of kit-owned files. Checks skip them (the kit checks them in its own repo).
{ echo "# docs-kit $VERSION: kit-owned files. install.sh writes this file; do not edit."
  sort -u "$TARGET/.docs-kit-manifest.tmp"; } > "$TARGET/.docs-kit-manifest"
rm -f "$TARGET/.docs-kit-manifest.tmp"
chmod +x "$TARGET"/scripts/*.sh "$TARGET"/scripts/git-hooks/*

# 2. Project-owned files: only if missing.
cd "$KIT_DIR/starter"
find . -type f | sort | while read -r f; do
  dest="$TARGET/${f#./}"
  if [ -e "$dest" ]; then
    echo "  = $f (kept, project-owned)"
    continue
  fi
  mkdir -p "$(dirname "$dest")"
  # Fill placeholders (escape for sed).
  esc() { printf '%s' "$1" | sed 's/[&|\\]/\\&/g'; }
  sed -e "s|__NAME__|$(esc "$NAME")|g" -e "s|__DESC__|$(esc "$DESC")|g" -e "s|__CHECK__|$(esc "$CHECK")|g" "$f" > "$dest"
  echo "  + $f"
done
# Plan-first lock: the starter settings are not copied over existing files.
if ! grep -q '"defaultMode"[[:space:]]*:[[:space:]]*"plan"' "$TARGET/.claude/settings.json" 2>/dev/null; then
  echo '  ! .claude/settings.json exists without "permissions": {"defaultMode": "plan"}.'
  echo '    Add it so Claude Code plans before it edits (see starter/.claude/settings.json).'
fi
if ! grep -q '^sandbox_mode[[:space:]]*=[[:space:]]*"read-only"' "$TARGET/.codex/config.toml" 2>/dev/null; then
  echo '  ! .codex/config.toml exists without sandbox_mode = "read-only".'
  echo '    Add it so Codex plans before it edits (see starter/.codex/config.toml).'
fi
mkdir -p "$TARGET/docs/flows" "$TARGET/docs/integrations" "$TARGET/contracts" "$TARGET/docs/plans/archive"
touch "$TARGET/docs/flows/.gitkeep" "$TARGET/docs/integrations/.gitkeep" "$TARGET/contracts/.gitkeep" "$TARGET/docs/plans/archive/.gitkeep"

# 3. One skills folder, linked for every AI tool.
for d in .claude .github .codex; do
  mkdir -p "$TARGET/$d"
  if [ -L "$TARGET/$d/skills" ]; then continue; fi
  if [ -e "$TARGET/$d/skills" ]; then
    echo "  ! $d/skills exists and is not a symlink: move its skills into .agents/skills, delete it, re-run"
    continue
  fi
  ln -s ../.agents/skills "$TARGET/$d/skills"; echo "  + $d/skills → ../.agents/skills"
done
if [ ! -f "$TARGET/.gemini/settings.json" ]; then
  mkdir -p "$TARGET/.gemini"
  printf '{\n  "context": {\n    "fileName": ["AGENTS.md"]\n  }\n}\n' > "$TARGET/.gemini/settings.json"
  echo "  + .gemini/settings.json"
fi

# Screenshots from scripts/ui.sh are local files, not part of the repo.
if ! grep -qx '.ui-shots/' "$TARGET/.gitignore" 2>/dev/null; then
  echo '.ui-shots/' >> "$TARGET/.gitignore"; echo "  + .gitignore: .ui-shots/"
fi

# Optional third-party skill (MIT, Next Level Builder), pinned to one release.
if [ "$UUPM" -eq 1 ]; then
  UUPM_TAG="v2.11.0"; dest="$TARGET/.agents/skills/ui-ux-pro-max"
  if [ -d "$dest" ]; then
    echo "  = .agents/skills/ui-ux-pro-max (kept; delete it to install again)"
  else
    tmp=$(mktemp -d)
    if git clone -q --depth 1 --branch "$UUPM_TAG" https://github.com/nextlevelbuilder/ui-ux-pro-max-skill.git "$tmp/r" 2>/dev/null; then
      cp -R "$tmp/r/.claude/skills/ui-ux-pro-max" "$dest"
      cp "$tmp/r/LICENSE" "$dest/LICENSE"
      printf 'Upstream: https://github.com/nextlevelbuilder/ui-ux-pro-max-skill\nRelease: %s\nLicense: MIT (see LICENSE)\nNeeds: python3\n' "$UUPM_TAG" > "$dest/UPSTREAM.md"
      echo "  + .agents/skills/ui-ux-pro-max ($UUPM_TAG, needs python3)"
    else
      echo "  ! could not download ui-ux-pro-max $UUPM_TAG from GitHub"
    fi
    rm -rf "$tmp"
  fi
fi

echo "$VERSION" > "$TARGET/.docs-kit-version"

# Hints for project-owned files that an older kit created without newer lines.
if [ "$OLD" != "none" ]; then
  grep -q 'WRITING.md' "$TARGET/AGENTS.md" 2>/dev/null || cat <<'HINT'

  ! AGENTS.md is project-owned, so the kit did not change it. Add this line under
    "Where to find more":
      - How to write docs (short sentences, clear rules) → `docs/WRITING.md`.
        Follow it for every doc, AGENTS.md, and SKILL.md you write.
  ! Add ./scripts/check-writing.sh to your check command.
HINT
  grep -q 'WORKFLOW.md' "$TARGET/AGENTS.md" 2>/dev/null || cat <<'HINT'

  ! New in 1.2.0: write this project's start steps in docs/WORKFLOW.md and
    branch/commit rules in .workflow.conf. Add this line to AGENTS.md:
      - How to start a feature, a bug fix, or a hotfix on THIS project → `docs/WORKFLOW.md`
  ! Add ./scripts/check-workflow.sh to your check command.
HINT
  grep -q '^## Before any code change' "$TARGET/AGENTS.md" 2>/dev/null || cat <<'HINT'

  ! New in 1.3.1: AGENTS.md needs a "## Before any code change" section that points
    to docs/WORKFLOW.md (branch rules apply to every change, so they can't be
    "open only when needed"). Copy it from starter/AGENTS.md in the docs-kit repo.
    check-ai-config.sh fails until it is there.
HINT
  grep -q 'Multi-step processes' "$TARGET/AGENTS.md" 2>/dev/null || cat <<'HINT'

  ! New in 1.10.2: flow docs are for every multi-step process, also inside one app
    (see "When a process gets a flow doc" in docs/README.md). In AGENTS.md, replace
       - How data moves between services / systems → `docs/flows/`
    with
       - Multi-step processes (checkout, procurement, login, password reset) → `docs/flows/`.
         When a process gets a flow doc: `docs/README.md`
    and in "Keeping docs current" replace the row "data passed to / from another system" with
       | a multi-step process: its steps, failure paths, statuses, or data | `docs/flows/<flow>.md` |
HINT
  grep -q '^WRITING_SKIP=' "$TARGET/.workflow.conf" 2>/dev/null || cat <<'HINT'

  ! New in 1.10.1: check-writing.sh checks only changed docs (use --all for every doc)
    and skips kit-owned files. To skip docs of your own (for example a PRD copied from
    elsewhere), add to .workflow.conf:
       WRITING_SKIP='docs/PRD.md'
    Commit .docs-kit-manifest (the list of kit-owned files).
HINT
  grep -q 'git -C' "$TARGET/AGENTS.md" 2>/dev/null || cat <<'HINT'

  ! New in 1.9.1: in AGENTS.md "Before any code change", step 2, after
    "Remove the worktree only after the developer says yes.", add:
       - In a worktree, run git as `git -C <worktree path> ...`. Commit your work there
         as you go. Never push a branch with uncommitted changes.
HINT
  grep -q 'docs/ui/README.md' "$TARGET/AGENTS.md" 2>/dev/null || cat <<'HINT'

  ! New in 1.8.0: UI work (design system, mockups, side-by-side comparison).
    Add the UI line to "Where to find more" and the UI row to "Keeping docs current"
    from starter/AGENTS.md. Copy the UI_* settings from starter/.workflow.conf.
    Add ./scripts/check-ui.sh to your check command. Guide: docs/ui/README.md.
HINT
  grep -q 'worktree.sh' "$TARGET/AGENTS.md" 2>/dev/null || cat <<'HINT'

  ! New in 1.7.0: the AI works in its own worktree (../<repo>-worktrees/ai-<task>-<name>).
    Copy the worktree lines of step 2 from starter/AGENTS.md. Optional settings:
    WORKTREE_ROOT and WORKTREE_SETUP in .workflow.conf; ignored files to copy in
    .worktreeinclude (see starter/).
HINT
  grep -q 'plan.sh list' "$TARGET/AGENTS.md" 2>/dev/null || cat <<'HINT'

  ! New in 1.6.0: plan files in docs/plans/ (see docs/plans/README.md).
    Copy the plan lines of step 2 and the "docs/plans/archive/ is history" line
    from starter/AGENTS.md. Add ./scripts/check-plans.sh to your check command.
HINT
  grep -q '^## Talking with the developer' "$TARGET/AGENTS.md" 2>/dev/null || cat <<'HINT'

  ! New in 1.5.0: add the "## Talking with the developer" section from
    starter/AGENTS.md (questions with suggested answers, options, what-can-you-do).
    Developers can read docs/AI.md or run ./scripts/ai-skills.sh.
HINT
  grep -q 'STOP and wait for approval' "$TARGET/AGENTS.md" 2>/dev/null || cat <<'HINT'

  ! New in 1.4.0: AGENTS.md "## Before any code change" needs the plan-first rule
    (send a plan, STOP, wait for approval). Copy step 2 from starter/AGENTS.md.
    check-ai-config.sh fails until it is there.
HINT
  if [ "$OLD" = "1.0.0" ] || [ "$OLD" = "1.1.0" ] || [ "$OLD" = "1.2.0" ]; then cat <<'HINT'

  ! New in 1.3.0: .workflow.conf can check the start branch, the MR target, and
    cherry-picks (LONG_LIVED_BRANCHES, BRANCH_RULES, CHERRY_PICK_BRANCH).
    See starter/.workflow.conf and examples/ in the docs-kit repo.
    Turn on the push check in each clone: git config core.hooksPath scripts/git-hooks
HINT
  fi
fi

if [ "$OLD" = "none" ]; then
cat <<EOF

Done. Next steps:
  1. CI: GitLab → add to .gitlab-ci.yml: include: [{ local: .gitlab/ci/docs-kit.yml }]
         GitHub → .github/workflows/docs-kit.yml runs on every PR. Make its checks required.
  2. Make "$CHECK" also run ./scripts/check-ai-config.sh, ./scripts/check-docs.sh
     ./scripts/check-writing.sh, ./scripts/check-workflow.sh, ./scripts/check-plans.sh,
     and ./scripts/check-ui.sh
  3. Write this project's branch flow in docs/WORKFLOW.md and the same rules in .workflow.conf
     (see examples/ in the docs-kit repo). Each developer turns on the push check once:
       git config core.hooksPath scripts/git-hooks
  4. Existing code? Ask your AI tool: "backfill the docs" (skill: backfill-docs)
     Project with UI? Set UI_* in .workflow.conf, then ask: "create the design system"
     New to the AI here? Read docs/AI.md, or ask the AI: "What can you do here?"
  5. Fill AGENTS.md rules and .docs-map, then commit.
EOF
fi
