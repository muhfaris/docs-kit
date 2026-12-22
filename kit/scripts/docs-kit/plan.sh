#!/bin/sh
# docs-kit: plan files in docs/plans/, with unique and sortable names.
#
#   ./scripts/docs-kit/plan.sh new --task CU-86abc123 --title "Volume discount" [--status draft|approved] [--branch NAME]
#   ./scripts/docs-kit/plan.sh status <plan file> draft|approved|in-progress
#   ./scripts/docs-kit/plan.sh close  <plan file> done|cancelled     (moves it to docs/plans/archive/)
#       A hotfix plan closes only when its commits are in the development branch too
#       (check-hotfix.sh). Not yet? Add --dev-later "<reason>": the reason goes in the plan.
#   ./scripts/docs-kit/plan.sh list                                  (active plans)
#
# File name: <UTC yyyymmdd-hhmm>-<task>-<slug>.md, e.g.
#   docs/plans/20261218-1645-CU-86abc123-volume-discount.md
set -eu

DIR="docs/plans"
ARCHIVE="$DIR/archive"
TEMPLATE="docs/_templates/plan.md"

die() { echo "plan: $*" >&2; exit 1; }

field() { sed -n "1,/^---\$/!b; s/^$2:[[:space:]]*//p" "$1" | head -1; }
set_field() { # file key value
  tmp=$(mktemp); awk -v k="$2" -v v="$3" '
    NR==1 && /^---$/ {fm=1; print; next}
    fm && /^---$/ {fm=0; print; next}
    fm && $0 ~ "^" k ":" {print k ": " v; next}
    {print}' "$1" > "$tmp" && cat "$tmp" > "$1" && rm -f "$tmp"
}
slug() { printf '%s' "$1" | tr '[:upper:]' '[:lower:]' | sed 's/[^a-z0-9]\{1,\}/-/g; s/^-//; s/-$//' | cut -c1-40 | sed 's/-$//'; }
active_files() { find "$DIR" -maxdepth 1 -name '*.md' ! -name README.md 2>/dev/null | sort; }

cmd="${1:-}"; [ $# -gt 0 ] && shift
case "$cmd" in
new)
  task=""; title=""; status="approved"; branch=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --task) task="$2"; shift 2 ;;
      --title) title="$2"; shift 2 ;;
      --status) status="$2"; shift 2 ;;
      --branch) branch="$2"; shift 2 ;;
      *) die "unknown option $1" ;;
    esac
  done
  [ -n "$title" ] || die "--title is required"
  case "$status" in draft|approved) ;; *) die "a new plan is draft or approved" ;; esac
  [ -f "$TEMPLATE" ] || die "no $TEMPLATE (install docs-kit)"
  [ -n "$branch" ] || branch=$(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo "")

  # One active plan per task: reuse it instead of making a second one.
  if [ -n "$task" ]; then
    for f in $(active_files); do
      if [ "$(field "$f" task)" = "$task" ]; then
        echo "$f"; echo "plan: an active plan for $task exists. Use it." >&2; exit 0
      fi
    done
  fi

  stamp=$(date -u +%Y%m%d-%H%M)
  name="$stamp"
  [ -n "$task" ] && name="$name-$(printf '%s' "$task" | sed 's/[^A-Za-z0-9-]/-/g')"
  name="$name-$(slug "$title")"
  path="$DIR/$name.md"; n=2
  while [ -e "$path" ] || [ -e "$ARCHIVE/$name.md" ]; do path="$DIR/$name-$n.md"; n=$((n+1)); done

  mkdir -p "$DIR" "$ARCHIVE"
  esc() { printf '%s' "$1" | sed 's/[&|\\]/\\&/g'; }
  sed -e "s|__STATUS__|$status|" -e "s|__TASK__|$(esc "$task")|" -e "s|__TITLE__|$(esc "$title")|g" \
      -e "s|__CREATED__|$(date -u +%Y-%m-%dT%H:%MZ)|" -e "s|__BRANCH__|$(esc "$branch")|" "$TEMPLATE" > "$path"
  echo "$path"
  ;;

status)
  f="${1:?plan file}"; s="${2:?status}"
  case "$s" in draft|approved|in-progress) ;; done|cancelled) die "use: plan.sh close $f $s" ;; *) die "status: draft|approved|in-progress" ;; esac
  [ -f "$f" ] || die "no file $f"
  set_field "$f" status "$s"
  if [ "$s" != "draft" ]; then
    b=$(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo ""); [ -n "$b" ] && set_field "$f" branch "$b"
  fi
  echo "$f: $s"
  ;;

close)
  f="${1:?plan file}"; s="${2:?done|cancelled}"; later=""
  [ "${3:-}" = "--dev-later" ] && later="${4:?--dev-later needs a reason}"
  case "$s" in done|cancelled) ;; *) die "close with done or cancelled" ;; esac
  [ -f "$f" ] || die "no file $f"
  case "$f" in "$ARCHIVE"/*) die "$f is already archived" ;; esac
  # The Result section needs real text (not only the template comment).
  result=$(sed -n '/^## Result/,/^## /p' "$f" | sed '1d; /^## /d; /^<!--.*-->$/d; /^[[:space:]]*$/d')
  [ -n "$result" ] || die "fill the '## Result' section first: what was built, what differs from the plan, follow-ups"
  # The work must be committed before the plan closes (only the plan itself may be open).
  other=$(git status --porcelain 2>/dev/null | sed 's/^...//; s/.* -> //' | grep -v -e "^$f\$" -e "^${f%.md}/" || true)
  if [ -n "$other" ]; then
    echo "plan: commit the work first. Uncommitted changes in $(pwd):" >&2
    printf '%s\n' "$other" | head -8 | sed 's/^/    /' >&2
    exit 1
  fi
  # A hotfix: its commits are in production. Development must have them too.
  b=$(field "$f" branch)
  if [ "$s" = done ] && [ -n "$b" ] && [ -x ./scripts/docs-kit/check-hotfix.sh ]; then
    hb=$(./scripts/docs-kit/check-hotfix.sh --branches); pb=${hb% *}; db=${hb#* }
    r() { git rev-parse -q --verify "refs/remotes/origin/$1" >/dev/null && echo "origin/$1" || { git rev-parse -q --verify "refs/heads/$1" >/dev/null && echo "$1"; }; }
    if [ "$pb" != - ] && [ "$db" != - ] && [ "$b" != "$pb" ] && [ "$b" != "$db" ]; then
      br=$(r "$b"); pr=$(r "$pb"); dr=$(r "$db")
      if [ -n "$br" ] && [ -n "$pr" ] && [ -n "$dr" ]; then
        todo=""
        for h in $(git log --cherry-pick --right-only --no-merges --format=%h "$dr...$br"); do
          git merge-base --is-ancestor "$h" "$pr" && todo="$todo $h"
        done
        if [ -n "$todo" ] && [ -z "$later" ]; then
          echo "plan: $b is a hotfix in $pb, but $db does not have these commits yet:" >&2
          for h in $todo; do echo "    $(git log -1 --format='%h %s' "$h")" >&2; done
          echo "  Bring them to $db (merge $pb into $db, or cherry-pick, see docs/WORKFLOW.md)." >&2
          echo "  Or close now with a reason: plan.sh close $f done --dev-later \"<reason>\"" >&2
          exit 1
        fi
        if [ -n "$todo" ]; then
          printf '\n- Not yet in %s (%s): %s\n' "$db" "$(echo $todo)" "$later" >> "$f"
        fi
      fi
    fi
  fi
  set_field "$f" status "$s"
  set_field "$f" closed "$(date -u +%Y-%m-%dT%H:%MZ)"
  mkdir -p "$ARCHIVE"
  dest="$ARCHIVE/$(basename "$f")"
  if git ls-files --error-unmatch "$f" >/dev/null 2>&1; then git mv "$f" "$dest"; else mv "$f" "$dest"; fi
  # Mockups and other files of the plan live in a folder with the same name.
  d="${f%.md}"
  if [ -d "$d" ]; then
    if [ -n "$(git ls-files "$d" 2>/dev/null)" ]; then git mv "$d" "$ARCHIVE/$(basename "$d")"; else mv "$d" "$ARCHIVE/"; fi
  fi
  echo "$dest"
  ;;

list)
  files=$(active_files)
  [ -n "$files" ] || { echo "No active plans."; exit 0; }
  printf '%-12s %-14s %-40s %s\n' STATUS TASK TITLE FILE
  for f in $files; do
    printf '%-12s %-14s %-40s %s\n' "$(field "$f" status)" "$(field "$f" task)" "$(field "$f" title | cut -c1-40)" "$f"
  done
  ;;

*) sed -n '2,10p' "$0"; exit 1 ;;
esac
