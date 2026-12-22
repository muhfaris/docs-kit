#!/usr/bin/env bash
# docs-kit installer / updater.
#
#   Install into a new project:
#     ./install.sh <project-dir> --name "Order Service" --desc "Takes orders..." --check "make check"
#   Update a project that already has the kit (after pulling a newer docs-kit):
#     ./install.sh <project-dir>
#   See what an update would change, without a change:
#     ./install.sh <project-dir> --dry-run
#   After an install or update, scripts/docs-kit/doctor.sh lists every part of the
#   setup that the project still misses, from any version.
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
TARGET="${1:?usage: install.sh <project-dir> [--name N] [--desc D] [--check CMD] [--host gitlab|github] [--with-ui-ux-pro-max] [--with-security-audit] [--force] [--dry-run]}"
TARGET="$(cd "$TARGET" && pwd)"
shift
NAME="$(basename "$TARGET")"; DESC="<What this service does, in 2 lines.>"; CHECK="make check"; UUPM=0; SECA=0; HOST=""; FORCE=0; DRY=0
# Versions of the optional add-ons (see "Optional third-party skills" below).
UUPM_REF="v2.11.0"
SECA_REF="ff8913ca900023b4b50b7d0db54fb9c321d7d29f"
# The version of an installed add-on, from its UPSTREAM.md (empty if none).
addon_ref() { [ -f "$1/UPSTREAM.md" ] || return 0; sed -nE 's/^(Release|Commit): *//p' "$1/UPSTREAM.md" | head -1; }
while [ $# -gt 0 ]; do
  case "$1" in
    --name)  NAME="$2";  shift 2 ;;
    --desc)  DESC="$2";  shift 2 ;;
    --check) CHECK="$2"; shift 2 ;;
    --with-ui-ux-pro-max) UUPM=1; shift ;;
    --with-security-audit) SECA=1; shift ;;
    --host) HOST="$2"; shift 2 ;;
    --force) FORCE=1; shift ;;
    --dry-run) DRY=1; shift ;;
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
# Reference copies of the starter files, so doctor.sh and the AI can see the current
# lines in every project (the project's own AGENTS.md and .workflow.conf are never changed).
mkdir -p "$WORK/ref/docs/_templates"
cp "$KIT_DIR/starter/AGENTS.md" "$WORK/ref/docs/_templates/starter-AGENTS.md"
cp "$KIT_DIR/starter/.workflow.conf" "$WORK/ref/docs/_templates/starter-workflow.conf"
printf '%s\t%s\n' "$WORK/ref" docs/_templates/starter-AGENTS.md "$WORK/ref" docs/_templates/starter-workflow.conf >> "$WORK/new"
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
if [ "$DRY" -eq 1 ]; then
  echo "Dry run: nothing is changed."
  echo
  echo "Kit files:"
  while IFS="$(printf '\t')" read -r root rel; do
    dest="$TARGET/$rel"
    if [ ! -e "$dest" ]; then echo "  + $rel"
    elif grep -qxF "$rel" "$WORK/own"; then echo "  ✗ $rel (yours, not the kit's: the update stops on it)"
    elif grep -qxF "$rel" "$WORK/edited"; then echo "  ✗ $rel (a kit file edited here: the update stops on it)"
    elif ! cmp -s "$root/$rel" "$dest"; then echo "  ~ $rel"
    fi
  done < "$WORK/new"
  while IFS= read -r rel; do
    grep -qxF "$rel" "$WORK/new-paths" && continue
    [ -f "$TARGET/$rel" ] || continue
    if grep -qxF "$rel" "$WORK/legacy-scripts"; then is_old_kit "$rel" && echo "  - $rel (moves to scripts/docs-kit/)"
    else echo "  - $rel (no longer part of docs-kit)"; fi
  done < <(sort -u "$WORK/old-paths" "$WORK/legacy-scripts")
  echo
  echo "Add-ons (.docs-kit-addons):"
  { [ -f "$TARGET/.docs-kit-addons" ] && awk '!/^#/ && NF' "$TARGET/.docs-kit-addons"; [ -f "$TARGET/.agents/skills/ui-ux-pro-max/UPSTREAM.md" ] && echo "ui-ux-pro-max -"; [ "$UUPM" -eq 1 ] && echo "ui-ux-pro-max -"; [ "$SECA" -eq 1 ] && echo "security-audit -"; } 2>/dev/null | sort -u -k1,1 | while read -r n r; do
    p=$(addon_ref "$TARGET/.agents/skills/$n")
    case "$n" in ui-ux-pro-max) want="$UUPM_REF" ;; security-audit) want="$SECA_REF" ;; *) want="?" ;; esac
    if [ -z "$p" ]; then echo "  + $n ($want)"; elif [ "$p" != "$want" ]; then echo "  ~ $n $p → $want"; else echo "  = $n"; fi
  done
  echo
  echo "Project files that are missing (added, never overwritten):"
  (cd "$KIT_DIR/starter" && find . -type f | sed 's#^\./##' | sort) | while IFS= read -r f; do
    [ -e "$TARGET/$f" ] || echo "  + $f"
  done
  echo
  echo "Setup check with this version's doctor (items marked + above are added by the update):"
  (cd "$TARGET" && bash "$KIT_DIR/kit/scripts/docs-kit/doctor.sh") || true
  { [ -s "$WORK/own" ] || [ -s "$WORK/edited" ]; } && exit 1
  exit 0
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
    echo "  or for a skill in .agents/custom/<skill>.md (see .agents/custom/README.md),"
    echo "  or ask for the change in the docs-kit repo."
  fi
  echo "  Or run again with --force: it overwrites them. Each one is saved first as <file>.before-docs-kit."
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
    elif grep -qxF "$rel" "$WORK/edited"; then
      cp "$dest" "$dest.before-docs-kit"; echo "  ~ $rel (your edits saved as $rel.before-docs-kit)"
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
    echo "    Other clones that still use the old hook path: run once in each"
    echo "      git config core.hooksPath scripts/docs-kit/git-hooks"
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

# Optional third-party skills (add-ons), each pinned to one version. .docs-kit-addons
# remembers them, so every update installs the version that this kit pins.
# An add-on folder belongs to docs-kit: do not edit it (an update replaces it).
#   ui-ux-pro-max   MIT, Next Level Builder. Needs python3.
#   security-audit  MIT, Cloudflare. Needs Node.js 18+ and git for its scripts.
addons_file="$TARGET/.docs-kit-addons"
wanted=""
[ -f "$addons_file" ] && wanted=$(awk '!/^#/ && NF { print $1 }' "$addons_file")
# A ui-ux-pro-max from before 1.13.0 (not in .docs-kit-addons yet).
[ -f "$TARGET/.agents/skills/ui-ux-pro-max/UPSTREAM.md" ] && wanted="$wanted ui-ux-pro-max"
[ "$UUPM" -eq 1 ] && wanted="$wanted ui-ux-pro-max"
[ "$SECA" -eq 1 ] && wanted="$wanted security-audit"
wanted=$(printf '%s\n' $wanted | sort -u | grep . || true)

addon_install() {  # name dest ref
  local tmp ok=no; tmp=$(mktemp -d)
  case "$1" in
    ui-ux-pro-max)
      if git clone -q --depth 1 --branch "$3" https://github.com/nextlevelbuilder/ui-ux-pro-max-skill.git "$tmp/r" 2>/dev/null; then
        rm -rf "$2"; cp -R "$tmp/r/.claude/skills/ui-ux-pro-max" "$2"; cp "$tmp/r/LICENSE" "$2/LICENSE"
        printf 'docs-kit add-on: do not edit this folder; docs-kit updates replace it.\nUpstream: https://github.com/nextlevelbuilder/ui-ux-pro-max-skill\nRelease: %s\nLicense: MIT (see LICENSE)\nNeeds: python3\n' "$3" > "$2/UPSTREAM.md"
        ok=yes
      fi ;;
    security-audit)
      if git init -q "$tmp/r" && git -C "$tmp/r" fetch -q --depth 1 https://github.com/cloudflare/security-audit-skill.git "$3" 2>/dev/null \
         && git -C "$tmp/r" checkout -q FETCH_HEAD 2>/dev/null; then
        rm -rf "$2"; cp -RL "$tmp/r/skills/security-audit" "$2"; cp "$tmp/r/LICENSE" "$2/LICENSE"
        find "$2" -name '*.test.*' -delete
        printf 'docs-kit add-on: do not edit this folder; docs-kit updates replace it.\nUpstream: https://github.com/cloudflare/security-audit-skill\nCommit: %s\nLicense: MIT (see LICENSE)\nNeeds: Node.js 18 or later, and git\nTests (*.test.*) are left out.\n' "$3" > "$2/UPSTREAM.md"
        ok=yes
      fi ;;
  esac
  rm -rf "$tmp"; [ "$ok" = yes ]
}
if [ -n "$wanted" ]; then
  { echo "# docs-kit add-ons: name and version. install.sh keeps each one at the version it pins."; } > "$WORK/addons"
  for name in $wanted; do
    case "$name" in ui-ux-pro-max) ref="$UUPM_REF" ;; security-audit) ref="$SECA_REF" ;; *) echo "  ! unknown add-on $name in .docs-kit-addons"; continue ;; esac
    dest="$TARGET/.agents/skills/$name"; have=$(addon_ref "$dest")
    short() { case "$1" in v*) echo "$1" ;; *) echo "$1" | cut -c1-7 ;; esac; }
    if [ -d "$dest" ] && [ -z "$have" ]; then
      echo "  ! .agents/skills/$name exists but is not a docs-kit add-on (no UPSTREAM.md): kept"; continue
    elif [ "$have" = "$ref" ]; then
      echo "  = .agents/skills/$name ($(short "$ref"))"
    elif addon_install "$name" "$dest" "$ref"; then
      if [ -n "$have" ]; then echo "  ~ .agents/skills/$name $(short "$have") → $(short "$ref")"; else echo "  + .agents/skills/$name ($(short "$ref"))"; fi
    else
      echo "  ! could not download the add-on $name $(short "$ref") from GitHub"; [ -n "$have" ] && ref="$have"
    fi
    echo "$name $ref" >> "$WORK/addons"
  done
  cp "$WORK/addons" "$addons_file"
fi

echo "$VERSION" > "$TARGET/.docs-kit-version"
# Where this kit comes from, so the upgrade-docs-kit skill can clone it on a new machine.
# Credentials in the URL (https://user:token@host/...) are removed.
src=$(git -C "$KIT_DIR" config --get remote.origin.url 2>/dev/null | sed -E 's#^(https?://)[^/@]+@#\1#' || true)
if [ -n "$src" ]; then echo "$src" > "$TARGET/.docs-kit-source"; fi

# Every part of the setup that the project still misses, from any version (not only the newest).
if [ "$OLD" != "none" ]; then
  echo
  echo "Setup check (scripts/docs-kit/doctor.sh):"
  if (cd "$TARGET" && bash scripts/docs-kit/doctor.sh); then :; else
    echo "  Fix the ✗ items: the exact lines are in docs/_templates/starter-AGENTS.md and"
    echo "  docs/_templates/starter-workflow.conf. Or ask the AI: \"upgrade docs-kit\" (skill upgrade-docs-kit)."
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
  6. Check the setup at any time: ./scripts/docs-kit/doctor.sh
EOF
fi
