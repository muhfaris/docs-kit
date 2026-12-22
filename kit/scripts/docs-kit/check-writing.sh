#!/bin/sh
# docs-kit: checks docs against docs/WRITING.md with Vale.
# Errors fail; warnings are shown but do not fail.
#
#   ./scripts/docs-kit/check-writing.sh          only the lines changed on this branch (the default, and CI)
#   ./scripts/docs-kit/check-writing.sh --all    every doc
#   ./scripts/docs-kit/check-writing.sh --kit    also the kit-owned files (for the docs-kit repo itself)
#   ./scripts/docs-kit/check-writing.sh <file>…  only these files
#   add --list to print the docs it would check, without Vale (audit-docs.sh uses it)
#
# Not checked:
#   - kit-owned files (listed in .docs-kit-manifest): the kit checks them in its own repo
#   - docs/WRITING.md (bad examples on purpose), docs/_templates/, docs/plans/
#   - WRITING_SKIP in .workflow.conf: this project's own list, for example
#     WRITING_SKIP='docs/PRD.md docs/imported/*'
#   - project folders with "Check writing: no" in docs/MAP.md (marketing, brand)
# POSIX sh, so it runs in the jdkato/vale image (CI installs git there).
set -eu

mode=changed; kit=no; list=no; files_arg=""
for a in "$@"; do
  case "$a" in
    --all) mode=all ;;
    --kit) kit=yes ;;
    --list) list=yes ;;
    -*) echo "check-writing: unknown option $a" >&2; exit 2 ;;
    *) mode=files; files_arg="$files_arg
$a" ;;
  esac
done

skip_globs=""
if [ -f .workflow.conf ]; then
  skip_globs=$(sed -n "s/^WRITING_SKIP='\(.*\)'[[:space:]]*\$/\1/p" .workflow.conf | tail -1)
fi
# Project folders with "Check writing: no" in docs/MAP.md (comments are not rows).
if [ -f docs/MAP.md ]; then
  map_skip=$(awk '{ s = s $0 "\n" } END { while ((i = index(s, "<!--")) > 0) { j = index(substr(s, i), "-->"); if (j == 0) { s = substr(s, 1, i - 1); break }; s = substr(s, 1, i - 1) substr(s, i + j + 2) }; printf "%s", s }' docs/MAP.md |
    awk -F'|' '$2 ~ /`docs\/[^`]+`/ { c = $(NF-1); gsub(/[ \t`*]/, "", c); if (tolower(c) == "no") { d = $2; gsub(/[ \t`]/, "", d); sub(/\/$/, "", d); print d "/*" } }')
  skip_globs="$skip_globs $map_skip"
fi

# Worktrees inside this folder (WORKTREE_ROOT='.worktrees'): their files are copies, skip them.
wt_dirs=$(here=$(pwd -P); git worktree list --porcelain 2>/dev/null | sed -n 's/^worktree //p' |
  while IFS= read -r p; do case "$p" in "$here"/*) printf '%s\n' "${p#"$here"/}" ;; esac; done)

# Docs that follow WRITING.md.
in_scope() {
  case "$1" in
    AGENTS.md|*/AGENTS.md|docs/*.md|.agents/skills/*/SKILL.md|.agents/custom/*.md) ;;
    *) return 1 ;;
  esac
  case "$1" in
    docs/WRITING.md|docs/_templates/*|docs/plans/*|*/_template.md|node_modules/*|vendor/*) return 1 ;;
  esac
  # Add-on skills (third-party, with UPSTREAM.md) follow their own style.
  case "$1" in .agents/skills/*/*) d=${1#.agents/skills/}; [ -f ".agents/skills/${d%%/*}/UPSTREAM.md" ] && return 1 ;; esac
  # Manifest lines: "<checksum>  <path>" (1.11.0+) or "<path>" (1.10.x).
  if [ "$kit" = no ] && [ -f .docs-kit-manifest ] && grep -v '^#' .docs-kit-manifest | awk '{print $NF}' | grep -qxF "$1"; then return 1; fi
  for w in $wt_dirs; do
    case "$1" in "$w"/*) return 1 ;; esac
  done
  for g in $skip_globs; do
    # shellcheck disable=SC2254
    case "$1" in $g) return 1 ;; esac
  done
  [ -f "$1" ]
}

case "$mode" in
  all)
    candidates=$( { [ -f AGENTS.md ] && echo AGENTS.md
      find . -name AGENTS.md -not -path './AGENTS.md' -not -path './node_modules/*' -not -path './vendor/*' -not -path './.git/*'
      [ -d docs ] && find docs -name '*.md'
      [ -d .agents/skills ] && find .agents/skills -name SKILL.md
      [ -d .agents/custom ] && find .agents/custom -name '*.md'
    } | sed 's#^\./##' | sort -u) ;;
  files)
    candidates=$(printf '%s\n' "$files_arg" | sed '/^$/d; s#^\./##') ;;
  changed)
    BASE="${CI_MERGE_REQUEST_DIFF_BASE_SHA:-${BASE:-${GITHUB_BASE_REF:+origin/$GITHUB_BASE_REF}}}"
    BASE="${BASE:-origin/main}"
    if ! git rev-parse --verify -q "$BASE" >/dev/null 2>&1; then
      echo "check-writing: base $BASE not found. Use --all, or set BASE=<branch>."
      exit 0
    fi
    candidates=$( { git diff --name-only --diff-filter=d "$BASE"...HEAD
      git diff --name-only --diff-filter=d
      git diff --name-only --diff-filter=d --cached
      git ls-files --others --exclude-standard
    } | sort -u) ;;
esac

files=""
for f in $candidates; do
  if in_scope "$f"; then files="$files $f"; fi
done

if [ "$list" = yes ]; then
  for f in $files; do echo "$f"; done
  exit 0
fi
if ! command -v vale >/dev/null 2>&1; then
  echo "check-writing: vale not installed, skipping (CI runs it). Install: https://vale.sh/docs/install"
  exit 0
fi

if [ -z "$files" ]; then
  echo "check-writing: no docs to check ($mode)"
  exit 0
fi
echo "check-writing: $(echo $files | wc -w | tr -d ' ') doc(s) ($mode)"
if [ "$mode" != changed ]; then
  # shellcheck disable=SC2086
  vale --no-wrap $files
  exit $?
fi

# Changed mode: report only the lines changed on this branch, so old text does not
# block a small edit. New and untracked files are checked whole.
mb=$(git merge-base "$BASE" HEAD 2>/dev/null || echo "$BASE")
ranges=$(for f in $files; do
  if git cat-file -e "$mb:$f" 2>/dev/null; then
    git diff -U0 "$mb" -- "$f" | awk -v f="$f" '/^@@ /{ split($3, a, ","); s = substr(a[1], 2) + 0; n = (a[2] == "") ? 1 : a[2] + 0; if (n > 0) print f " " s " " (s + n - 1) }'
  else
    echo "$f 1 999999999"
  fi
done)

tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
printf '%s\n' "$ranges" > "$tmp/ranges"
st=0
# shellcheck disable=SC2086
vale --output=line $files > "$tmp/all" 2>&1 || st=$?
# shellcheck disable=SC2086
vale --output=line --minAlertLevel=error $files > "$tmp/errors" 2>/dev/null || true

# Lines that are not alerts (path:line:col:check:message) mean Vale itself failed.
if grep -vqE '^[^:]+:[0-9]+:[0-9]+:[^:]+:' "$tmp/all"; then
  cat "$tmp/all"
  [ "$st" -ne 0 ] && exit "$st"
fi

# Vale prints absolute paths by default: make them relative to this folder.
awk -v rf="$tmp/ranges" -v ef="$tmp/errors" -v p1="$(pwd -P)/" -v p2="$PWD/" '
  BEGIN {
    while ((getline l < rf) > 0) { split(l, r, " "); n++; rp[n] = r[1]; rs[n] = r[2]; re[n] = r[3] }
    while ((getline l < ef) > 0) err[l] = 1
  }
  /^[^:]+:[0-9]+:[0-9]+:[^:]+:/ {
    split($0, p, ":"); ln = p[2] + 0; keep = 0
    if (index(p[1], p1) == 1) p[1] = substr(p[1], length(p1) + 1)
    else if (index(p[1], p2) == 1) p[1] = substr(p[1], length(p2) + 1)
    sub(/^\.\//, "", p[1])
    for (i = 1; i <= n; i++) if (rp[i] == p[1] && ln >= rs[i] && ln <= re[i]) { keep = 1; break }
    if (!keep) { old++; next }
    lvl = ($0 in err) ? "error" : "warning"
    msg = $0; sub(/^[^:]+:[0-9]+:[0-9]+:[^:]+:/, "", msg)
    printf "%s:%s:%s  %-7s %s  %s\n", p[1], p[2], p[3], lvl, p[4], msg
    if (lvl == "error") e++; else w++
  }
  END {
    printf "check-writing: %d error(s), %d warning(s) on changed lines", e, w
    if (old) printf "; %d more on old lines (not counted; see them with --all or the file name)", old
    printf "\n"
    exit (e > 0) ? 1 : 0
  }' "$tmp/all"
