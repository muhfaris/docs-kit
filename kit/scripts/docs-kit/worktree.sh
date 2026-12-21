#!/usr/bin/env bash
# docs-kit: separate folders (git worktrees) so the AI and the developer can
# change code at the same time without touching each other's files.
#
#   ./scripts/docs-kit/worktree.sh new --plan <plan file> --start <start branch> --branch <new branch>
#       AI worktree from an approved plan. Creates <root>/ai-<task>-<name>, moves the
#       plan into it, commits the plan as the first commit, and locks the worktree.
#   ./scripts/docs-kit/worktree.sh new --owner dev --task CU-1 --title "Name" --start main --branch feature/CU-1-name
#       A worktree for a developer (prefix dev-), no plan needed.
#   ./scripts/docs-kit/worktree.sh list
#       (plain git: `git worktree list -v` shows the lock reason "AI: <task> <title>")
#       Every worktree: who owns it (ai/dev), branch, plan status, task, last commit, open changes.
#   ./scripts/docs-kit/worktree.sh remove <name or path> [--force]
#       Removes the folder after the work is done. The branch stays.
#       Refuses while there are uncommitted changes or an active plan.
#
# Settings in .workflow.conf (optional):
#   WORKTREE_ROOT='../order-service-worktrees'   default: ../<repo>-worktrees
#   WORKTREE_ROOT='.worktrees'                   inside the project (git ignores it, see ignore_inside)
#   WORKTREE_SETUP='go mod download'             runs in each new worktree
# Files that git ignores but the worktree needs (.env, ...): list them in .worktreeinclude.
set -euo pipefail

die() { echo "worktree: $*" >&2; exit 1; }
main=$(git worktree list --porcelain | awk '/^worktree /{print substr($0,10); exit}')
[ -n "$main" ] || die "not in a git repository"
repo=$(basename "$main")
conf="$main/.workflow.conf"
get() { [ -f "$conf" ] && sed -n "s/^$1='\(.*\)'[[:space:]]*$/\1/p" "$conf" | tail -1 || true; }
root=$(get WORKTREE_ROOT); [ -n "$root" ] || root="../$repo-worktrees"
case "$root" in /*) ;; *) root="$main/$root" ;; esac
[ -d "$root" ] && root=$(cd "$root" && pwd)
setup=$(get WORKTREE_SETUP)
remote=$(get REMOTE); remote=${remote:-origin}

field() { sed -n "1,/^---\$/!b; s/^$2:[[:space:]]*//p" "$1" | head -1; }
slug() { printf '%s' "$1" | tr '[:upper:]' '[:lower:]' | sed 's/[^a-z0-9]\{1,\}/-/g; s/^-//; s/-$//' | cut -c1-40 | sed 's/-$//'; }
# A worktree folder inside the project must be ignored by git there, or
# `git add -A` in the project adds the worktrees as embedded repositories.
# Adds it to .git/info/exclude (this clone only, nothing to commit).
ignore_inside() {
  local m rel excl
  m=$(cd "$main" && pwd -P)
  case "$1/" in "$m/"*) ;; *) return 0 ;; esac
  [ "$1" != "$m" ] || die "WORKTREE_ROOT is the project folder itself. Use a subfolder, for example '.worktrees'."
  rel=${1#"$m"/}
  git -C "$m" check-ignore -q "$rel/x" && return 0
  excl="$(cd "$m" && cd "$(git rev-parse --git-common-dir)" && pwd -P)/info/exclude"
  mkdir -p "$(dirname "$excl")"
  printf '/%s/\n' "$rel" >> "$excl"
  echo "worktree: added /$rel/ to .git/info/exclude, so git in the project ignores the worktrees."
  echo "worktree: also exclude $rel from tools that scan the whole folder (tsconfig, ESLint, Jest, Tailwind)."
}
active_plan() { find "$1/docs/plans" -maxdepth 1 -name '*.md' ! -name README.md 2>/dev/null | sort | head -1; }

cmd="${1:-}"; [ $# -gt 0 ] && shift
case "$cmd" in
new)
  plan=""; task=""; title=""; start=""; branch=""; owner="ai"; message=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --plan) plan="$2"; shift 2 ;;
      --task) task="$2"; shift 2 ;;
      --title) title="$2"; shift 2 ;;
      --start) start="$2"; shift 2 ;;
      --branch) branch="$2"; shift 2 ;;
      --owner) owner="$2"; shift 2 ;;
      --message) message="$2"; shift 2 ;;
      *) die "unknown option $1" ;;
    esac
  done
  case "$owner" in ai|dev) ;; *) die "--owner is ai or dev" ;; esac
  [ -n "$start" ] && [ -n "$branch" ] || die "--start and --branch are required"
  if [ -n "$plan" ]; then
    [ -f "$plan" ] || die "no plan file $plan"
    plan=$(cd "$(dirname "$plan")" && pwd)/$(basename "$plan")
    task=$(field "$plan" task); title=$(field "$plan" title)
  fi
  [ "$owner" = "dev" ] || [ -n "$plan" ] || die "an AI worktree needs --plan (the approved plan)"
  [ -n "$title" ] || die "--title is required"

  name="$owner"
  [ -n "$task" ] && name="$name-$(printf '%s' "$task" | sed 's/[^A-Za-z0-9-]/-/g')"
  name="$name-$(slug "$title")"
  mkdir -p "$root"; root=$(cd "$root" && pwd -P)
  ignore_inside "$root"
  path="$root/$name"; n=2
  while [ -e "$path" ]; do path="$root/$name-$n"; n=$((n+1)); done

  # Start from the remote copy of the start branch, like docs/WORKFLOW.md says.
  git -C "$main" fetch -q "$remote" "$start" 2>/dev/null || echo "worktree: could not fetch $remote/$start, using what is local" >&2
  ref="$start"
  git -C "$main" rev-parse --verify -q "$remote/$start" >/dev/null && ref="$remote/$start"

  reason="$(printf '%s' "$owner" | tr '[:lower:]' '[:upper:]'): ${task:+$task }$title"
  git -C "$main" worktree add -q -b "$branch" "$path" "$ref"
  git -C "$main" worktree lock --reason "$reason" "$path"

  # Copy ignored files the worktree needs (same file Claude Code and Codex read).
  if [ -f "$main/.worktreeinclude" ]; then
    shopt -s nullglob dotglob
    while IFS= read -r pat || [ -n "$pat" ]; do
      case "$pat" in ''|'#'*) continue ;; esac
      ( cd "$main" && for f in $pat; do
          [ -e "$path/$f" ] && continue
          mkdir -p "$path/$(dirname "$f")"; cp -R "$f" "$path/$f"; echo "  copied $f" >&2
        done )
    done < "$main/.worktreeinclude"
  fi

  if [ -n "$setup" ]; then
    echo "  setup: $setup" >&2
    ( cd "$path" && sh -c "$setup" ) >&2 || echo "worktree: setup failed, run it again in $path" >&2
  fi

  if [ -n "$plan" ]; then
    mkdir -p "$path/docs/plans"
    dest="$path/docs/plans/$(basename "$plan")"
    mv "$plan" "$dest"
    # Mockups and other files of the plan (folder with the same name).
    pdir="${plan%.md}"
    if [ -d "$pdir" ]; then mv "$pdir" "$path/docs/plans/"; fi
    (
      cd "$path"
      ./scripts/docs-kit/plan.sh status "$dest" approved >/dev/null
      git add "$dest"
      if [ -d "${dest%.md}" ]; then git add "${dest%.md}"; fi
      git commit -q -m "${message:-plan: ${task:+$task }$title}"
    )
    echo "  plan committed: docs/plans/$(basename "$plan")" >&2
  fi

  echo "$path"
  echo "worktree: '$name' on branch $branch, locked ($reason)." >&2
  echo "worktree: run git there as: git -C \"$path\" ... ; commit before you push." >&2
  ;;

list)
  printf '%-4s %-38s %-34s %-12s %-14s %-14s %s\n' WHO FOLDER BRANCH PLAN TASK LAST_COMMIT OPEN_CHANGES
  git -C "$main" worktree list --porcelain | awk '
    /^worktree /{p=substr($0,10)} /^branch /{b=substr($0,19)} /^detached/{b="(detached)"}
    /^$/{if(p!="")print p"\t"b; p="";b=""} END{if(p!="")print p"\t"b}' |
  while IFS=$'\t' read -r p b; do
    [ "$p" = "$main" ] && who="main" || who=$(basename "$p" | sed -n 's/^\(ai\|dev\)-.*/\1/p')
    [ -n "$who" ] || who="?"
    pf=$(active_plan "$p"); ps="-"; pt="-"
    [ -n "$pf" ] && { ps=$(field "$pf" status); pt=$(field "$pf" task); }
    last=$(git -C "$p" log -1 --format=%cr 2>/dev/null || echo "-")
    open=$(git -C "$p" status --porcelain 2>/dev/null | wc -l | tr -d ' ')
    printf '%-4s %-38s %-34s %-12s %-14s %-14s %s\n' "$who" "$(basename "$p")" "$b" "$ps" "$pt" "$last" "$open files"
  done
  ;;

remove)
  target="${1:?worktree name or path}"; force="${2:-}"
  path="$target"; [ -d "$path" ] || path="$root/$target"
  [ -d "$path" ] || die "no worktree $target"
  path=$(cd "$path" && pwd)
  [ "$path" != "$main" ] || die "this is the main folder, not a worktree"
  branch=$(git -C "$path" rev-parse --abbrev-ref HEAD)
  if [ "$force" != "--force" ]; then
    [ -z "$(git -C "$path" status --porcelain)" ] || die "$path has uncommitted changes. Commit them, or ask the developer about --force."
    pf=$(active_plan "$path")
    [ -z "$pf" ] || die "$path has an active plan ($(basename "$pf")). Close it first (skill close-plan)."
  fi
  pushed="no"
  git -C "$main" rev-parse --verify -q "$remote/$branch" >/dev/null \
    && [ -z "$(git -C "$main" rev-list "$remote/$branch..$branch" 2>/dev/null)" ] && pushed="yes"
  git -C "$main" worktree unlock "$path" 2>/dev/null || true
  git -C "$main" worktree remove ${force:+--force} "$path"
  git -C "$main" worktree prune
  echo "Removed $path."
  echo "Branch $branch is kept (pushed to $remote: $pushed)."
  echo "Close any AI session that still runs in that folder."
  ;;

*) sed -n '2,22p' "$0"; exit 1 ;;
esac
