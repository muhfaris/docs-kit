#!/usr/bin/env bash
# docs-kit installer / updater.
#
#   Install into a new project:
#     ./install.sh <project-dir> --name "Order Service" --desc "Takes orders..." --check "make check"
#   Update a project that already has the kit (after pulling a newer docs-kit):
#     ./install.sh <project-dir>
#
# Two kinds of files:
#   kit/      KIT-OWNED. Same in every project. Replaced on every run, but never over
#             a file the kit did not install, or a kit file edited in the project
#             (see "1. Kit-owned files" below; --force overrides).
#             (docs index, templates, skills, scripts in scripts/docs-kit/, MR template, CI job)
#   starter/  PROJECT-OWNED. Copied only if missing. Never overwritten.
#             (AGENTS.md, domain.md, glossary.md, pitfalls.md, .docs-map)
set -euo pipefail

KIT_DIR="$(cd "$(dirname "$0")" && pwd)"
TARGET="${1:?usage: install.sh <project-dir> [--name N] [--desc D] [--check CMD] [--host gitlab|github] [--with-ui-ux-pro-max] [--force]}"
TARGET="$(cd "$TARGET" && pwd)"
shift
NAME="$(basename "$TARGET")"; DESC="<What this service does, in 2 lines.>"; CHECK="make check"; UUPM=0; HOST=""; FORCE=0
while [ $# -gt 0 ]; do
  case "$1" in
    --name)  NAME="$2";  shift 2 ;;
    --desc)  DESC="$2";  shift 2 ;;
    --check) CHECK="$2"; shift 2 ;;
    --with-ui-ux-pro-max) UUPM=1; shift ;;
    --host) HOST="$2"; shift 2 ;;
    --force) FORCE=1; shift ;;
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

# 1. Kit-owned files.
#    The manifest (.docs-kit-manifest) lists every kit-owned file with its checksum.
#    The installer checks every file first and changes nothing when it finds:
#      - a file it would write that the kit did not install (it is yours), or
#      - a kit file that someone edited in the project.
#    --force overwrites them; your own files are saved as <file>.before-docs-kit.
#    Since 1.11.0 the kit scripts live in scripts/docs-kit/; an older layout
#    (kit scripts directly in scripts/) is migrated automatically.
sha() { if command -v sha256sum >/dev/null 2>&1; then sha256sum "$1" | cut -d' ' -f1; else shasum -a 256 "$1" | cut -d' ' -f1; fi; }
MANIFEST="$TARGET/.docs-kit-manifest"
WORK=$(mktemp -d); trap 'rm -rf "$WORK"' EXIT

# Old manifest: "<sha>  <path>" (1.11.0+), "<path>" (1.10.1-1.10.2), or none (older).
touch "$WORK/old"
[ -f "$MANIFEST" ] && grep -v '^#' "$MANIFEST" | sed '/^[[:space:]]*$/d' > "$WORK/old" || true
awk '{print $NF}' "$WORK/old" | sort -u > "$WORK/old-paths"
old_sha() { awk -v p="$1" 'NF==2 && $2==p {print $1}' "$WORK/old"; }

# Files of this version: "<source dir>\t<path>".
for root in "$KIT_DIR/kit" "$KIT_DIR/hosts/$HOST"; do
  (cd "$root" && find . -type f | sed 's#^\./##' | sort) | while IFS= read -r rel; do printf '%s\t%s\n' "$root" "$rel"; done
done > "$WORK/new"
cut -f2 "$WORK/new" | sort -u > "$WORK/new-paths"

# Kit scripts as they were placed before 1.11.0 (directly in scripts/).
(cd "$KIT_DIR/kit/scripts/docs-kit" && find . -type f | sed 's#^\./#scripts/#' | sort) > "$WORK/legacy-scripts"

# Was this path installed by the kit before? A manifest says so; a project from before
# the manifest (1.10.0 and older) counts every kit path and legacy script path as the kit's.
is_old_kit() {
  if [ -s "$WORK/old-paths" ]; then grep -qxF "$1" "$WORK/old-paths"
  elif [ "$OLD" != "none" ]; then grep -qxF "$1" "$WORK/new-paths" || grep -qxF "$1" "$WORK/legacy-scripts"
  else return 1; fi
}

FORCE=${FORCE:-0}
: > "$WORK/own"; : > "$WORK/edited"; : > "$WORK/inside"
# The project's own docs folders (docs/MAP.md): the kit never writes into them.
own_dirs=""
[ -f "$TARGET/docs/MAP.md" ] && own_dirs=$(cd "$TARGET" && awk '{ s = s $0 "\n" } END { while ((i = index(s, "<!--")) > 0) { j = index(substr(s, i), "-->"); if (j == 0) { s = substr(s, 1, i - 1); break }; s = substr(s, 1, i - 1) substr(s, i + j + 2) }; printf "%s", s }' docs/MAP.md | grep -oE '`docs/[^/`]+/?`' | sed -E 's#`(docs/[^/`]+)/?`#\1#' | sort -u)
while IFS="$(printf '\t')" read -r root rel; do
  for d in $own_dirs; do
    case "$rel" in "$d"/*) is_old_kit "$rel" || echo "$rel" >> "$WORK/inside" ;; esac
  done
done < "$WORK/new"
while IFS="$(printf '\t')" read -r root rel; do
  dest="$TARGET/$rel"
  [ -e "$dest" ] || continue
  cur=$(sha "$dest"); new=$(sha "$root/$rel")
  [ "$cur" = "$new" ] && continue
  if is_old_kit "$rel"; then
    o=$(old_sha "$rel")
    if [ -n "$o" ] && [ "$o" != "$cur" ]; then echo "$rel" >> "$WORK/edited"; fi
  else
    echo "$rel" >> "$WORK/own"
  fi
done < "$WORK/new"

if [ -s "$WORK/inside" ]; then
  echo
  echo "✗ This docs-kit version wants to add files inside folders that docs/MAP.md lists as yours:"
  sed 's/^/    /' "$WORK/inside"
  echo "  Rename your folder (and its row in docs/MAP.md), then run install.sh again."
  echo "Nothing was changed."
  exit 1
fi
if { [ -s "$WORK/own" ] || [ -s "$WORK/edited" ]; } && [ "$FORCE" -ne 1 ]; then
  echo
  if [ -s "$WORK/own" ]; then
    echo "✗ These files exist in the project, but docs-kit did not install them:"
    sed 's/^/    /' "$WORK/own"
    echo "  docs-kit wants to write its own file at the same path."
    echo "  Move or rename yours, then run install.sh again."
  fi
  if [ -s "$WORK/edited" ]; then
    echo "✗ These kit files were edited in the project (changes would be lost):"
    sed 's/^/    /' "$WORK/edited"
    echo "  Put project changes in project-owned files (AGENTS.md, docs/WORKFLOW.md, .workflow.conf),"
    echo "  or ask for the change in the docs-kit repo."
  fi
  echo "  Or run again with --force: it overwrites them (your own files are saved as <file>.before-docs-kit)."
  echo "Nothing was changed."
  exit 1
fi

# Apply: copy the kit files.
while IFS="$(printf '\t')" read -r root rel; do
  src="$root/$rel"; dest="$TARGET/$rel"
  mkdir -p "$(dirname "$dest")"
  if [ ! -e "$dest" ]; then
    echo "  + $rel"
  elif ! cmp -s "$src" "$dest"; then
    if grep -qxF "$rel" "$WORK/own"; then
      cp "$dest" "$dest.before-docs-kit"; echo "  ~ $rel (yours saved as $rel.before-docs-kit)"
    else
      echo "  ~ $rel (updated)"
    fi
  fi
  cp "$src" "$dest"
done < "$WORK/new"
chmod +x "$TARGET"/scripts/docs-kit/*.sh "$TARGET"/scripts/docs-kit/git-hooks/*

# Migrate the layout before 1.11.0: kit scripts directly in scripts/.
STUB="scripts/git-hooks/pre-push"
MIGRATED=0
while IFS= read -r rel; do
  [ -f "$TARGET/$rel" ] || continue
  # During 1.11.x the old hook path holds a forwarding hook (below): leave it.
  if [ "$rel" = "$STUB" ] && grep -q 'docs-kit 1.11: the hooks moved' "$TARGET/$rel"; then case "$VERSION" in 1.11.*) continue ;; esac; fi
  is_old_kit "$rel" || continue          # a file of yours with the same name: keep it
  rm -f "$TARGET/$rel"; MIGRATED=1
  if [ "$rel" = "$STUB" ] && grep -qxF "$STUB" "$WORK/old-paths" && ! grep -qxF "$STUB" "$WORK/new-paths"; then
    echo "  - $rel (forwarding hook, no longer needed)"
  else
    echo "  - $rel (moved to scripts/docs-kit/)"
  fi
done < "$WORK/legacy-scripts"
if [ "$MIGRATED" -eq 1 ]; then
  rmdir "$TARGET/scripts/git-hooks" 2>/dev/null || true

  # Paths in project-owned files: scripts/<kit script> → scripts/docs-kit/<kit script>.
  names=$(sed -n 's#^scripts/\([^/]*\)\.sh$#\1#p' "$WORK/legacy-scripts" | paste -sd'|' -)
  for f in $(cd "$TARGET" && { find . -name AGENTS.md -not -path '*/node_modules/*' -not -path '*/vendor/*' -not -path './.git/*'
             ls -d CLAUDE.md GEMINI.md README.md Makefile makefile GNUmakefile justfile Justfile Taskfile.yml Taskfile.yaml \
               package.json .pre-commit-config.yaml lefthook.yml .gitlab-ci.yml .workflow.conf docs/WORKFLOW.md .husky/pre-push 2>/dev/null; } \
             | sed 's#^\./##' | sort -u); do
    file="$TARGET/$f"
    sed -E -e "s#(^|[^A-Za-z0-9_/.-])(\./)?scripts/($names)\.sh#\1\2scripts/docs-kit/\3.sh#g" \
           -e "s#(^|[^A-Za-z0-9_/.-])(\./)?scripts/git-hooks#\1\2scripts/docs-kit/git-hooks#g" "$file" > "$WORK/rewritten"
    if ! cmp -s "$file" "$WORK/rewritten"; then
      echo "  ~ $f (paths updated to scripts/docs-kit/):"
      { diff -u "$file" "$WORK/rewritten" || true; } | grep -vE '^(---|\+\+\+) ' | grep -E '^[-+]' | sed 's/^/      /'
      cat "$WORK/rewritten" > "$file"
    fi
  done

  # This clone's git hooks.
  if [ "$(git -C "$TARGET" config --get core.hooksPath 2>/dev/null || true)" = "scripts/git-hooks" ]; then
    git -C "$TARGET" config core.hooksPath scripts/docs-kit/git-hooks
    echo "  ~ git config core.hooksPath scripts/docs-kit/git-hooks (this clone)"
  fi
fi

# Other clones still have core.hooksPath=scripts/git-hooks. During 1.11.x a small
# hook there forwards to the new one and tells the developer to switch.
if [ "$MIGRATED" -eq 1 ] || grep -qxF "$STUB" "$WORK/old-paths"; then
  case "$VERSION" in
    1.11.*)
      mkdir -p "$TARGET/scripts/git-hooks"
      cat > "$TARGET/$STUB" <<'STUBEOF'
#!/bin/sh
# docs-kit 1.11: the hooks moved to scripts/docs-kit/git-hooks. This file forwards
# to them for clones that still use the old path. docs-kit removes it in 1.12.
echo "docs-kit: the push checks moved. Run once in this clone:" >&2
echo "  git config core.hooksPath scripts/docs-kit/git-hooks" >&2
exec ./scripts/docs-kit/git-hooks/pre-push
STUBEOF
      chmod +x "$TARGET/$STUB"
      printf '%s\t%s\n' "STUB" "$STUB" >> "$WORK/new"
      ;;
  esac
fi

# Kit files that this version no longer has: delete them if nobody edited them.
cut -f2 "$WORK/new" | sort -u > "$WORK/new-paths"
while IFS= read -r rel; do
  grep -qxF "$rel" "$WORK/new-paths" && continue
  grep -qxF "$rel" "$WORK/legacy-scripts" && continue   # handled by the migration
  [ -f "$TARGET/$rel" ] || continue
  o=$(old_sha "$rel")
  if [ -n "$o" ] && [ "$o" != "$(sha "$TARGET/$rel")" ]; then
    echo "  ! $rel is no longer part of docs-kit, but it was edited here: kept. Delete it if you do not need it."
  else
    rm -f "$TARGET/$rel"; echo "  - $rel (no longer part of docs-kit)"
    rmdir -p "$(dirname "$TARGET/$rel")" 2>/dev/null || true
  fi
done < "$WORK/old-paths"

# The new manifest: every kit-owned file with its checksum.
{ echo "# docs-kit $VERSION: kit-owned files and their checksums. install.sh writes this file; do not edit."
  cut -f2 "$WORK/new" | sort -u | while IFS= read -r rel; do printf '%s  %s\n' "$(sha "$TARGET/$rel")" "$rel"; done
} > "$MANIFEST"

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
mkdir -p "$TARGET/docs/flows" "$TARGET/docs/integrations" "$TARGET/contracts" "$TARGET/docs/plans/archive" "$TARGET/docs/product/prd"
touch "$TARGET/docs/flows/.gitkeep" "$TARGET/docs/integrations/.gitkeep" "$TARGET/contracts/.gitkeep" "$TARGET/docs/plans/archive/.gitkeep" "$TARGET/docs/product/prd/.gitkeep"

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

# Screenshots from scripts/docs-kit/ui.sh are local files, not part of the repo.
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
  ! Add ./scripts/docs-kit/check-writing.sh to your check command.
HINT
  grep -q 'WORKFLOW.md' "$TARGET/AGENTS.md" 2>/dev/null || cat <<'HINT'

  ! New in 1.2.0: write this project's start steps in docs/WORKFLOW.md and
    branch/commit rules in .workflow.conf. Add this line to AGENTS.md:
      - How to start a feature, a bug fix, or a hotfix on THIS project → `docs/WORKFLOW.md`
  ! Add ./scripts/docs-kit/check-workflow.sh to your check command.
HINT
  grep -q '^## Before any code change' "$TARGET/AGENTS.md" 2>/dev/null || cat <<'HINT'

  ! New in 1.3.1: AGENTS.md needs a "## Before any code change" section that points
    to docs/WORKFLOW.md (branch rules apply to every change, so they can't be
    "open only when needed"). Copy it from starter/AGENTS.md in the docs-kit repo.
    check-ai-config.sh fails until it is there.
HINT
  grep -q 'docs/MAP.md' "$TARGET/AGENTS.md" 2>/dev/null || cat <<'HINT'

  ! New in 1.11.1: folders of your own in docs/ (marketing, runbooks, decisions, ...),
    listed in docs/MAP.md, and docs/product/ for PRDs, personas, and roadmap.
    docs-kit never changes your folders. In AGENTS.md, under "Where to find more", add:
       - What the product must do and for whom (PRD, personas, roadmap) → `docs/product/`.
         Read the PRD before you plan a feature.
       - This project's own docs folders (content that fits no kit folder) → `docs/MAP.md`
    and in "Keeping docs current" add the rows:
       | what a feature must do (scope, requirements) | its PRD in `docs/product/prd/`. Ask first: the product owner owns it. |
       | a kind of doc that fits no folder | a new folder. Ask first. List it in `docs/MAP.md` |
       | a file that the app reads (page text, logo) | keep it in the app's folder, not in `docs/` |
    check-ai-config.sh now fails on a docs/ folder that no list mentions.
    MAP.md column "Check writing: no" makes check-writing.sh skip a folder.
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
    Add ./scripts/docs-kit/check-ui.sh to your check command. Guide: docs/ui/README.md.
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
    from starter/AGENTS.md. Add ./scripts/docs-kit/check-plans.sh to your check command.
HINT
  grep -q '^## Talking with the developer' "$TARGET/AGENTS.md" 2>/dev/null || cat <<'HINT'

  ! New in 1.5.0: add the "## Talking with the developer" section from
    starter/AGENTS.md (questions with suggested answers, options, what-can-you-do).
    Developers can read docs/AI.md or run ./scripts/docs-kit/ai-skills.sh.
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
    Turn on the push check in each clone: git config core.hooksPath scripts/docs-kit/git-hooks
HINT
  fi
fi

if [ "$OLD" = "none" ]; then
cat <<EOF

Done. Next steps:
  1. CI: GitLab → add to .gitlab-ci.yml: include: [{ local: .gitlab/ci/docs-kit.yml }]
         GitHub → .github/workflows/docs-kit.yml runs on every PR. Make its checks required.
  2. Make "$CHECK" also run ./scripts/docs-kit/check-ai-config.sh, ./scripts/docs-kit/check-docs.sh
     ./scripts/docs-kit/check-writing.sh, ./scripts/docs-kit/check-workflow.sh, ./scripts/docs-kit/check-plans.sh,
     and ./scripts/docs-kit/check-ui.sh
  3. Write this project's branch flow in docs/WORKFLOW.md and the same rules in .workflow.conf
     (see examples/ in the docs-kit repo). Each developer turns on the push check once:
       git config core.hooksPath scripts/docs-kit/git-hooks
  4. Existing code? Ask your AI tool: "backfill the docs" (skill: backfill-docs)
     Project with UI? Set UI_* in .workflow.conf, then ask: "create the design system"
     New to the AI here? Read docs/AI.md, or ask the AI: "What can you do here?"
  5. Fill AGENTS.md rules and .docs-map, then commit.
EOF
fi
