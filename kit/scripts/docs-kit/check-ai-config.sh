#!/usr/bin/env bash
# Keeps the AI setup the same for every tool:
# one rules file (AGENTS.md), one skills folder (.agents/skills).
set -euo pipefail
fail=0

# 1. AGENTS.md is the only rules file. A CLAUDE.md or GEMINI.md would
#    silently override it for those tools.
for f in CLAUDE.md GEMINI.md .cursorrules .github/copilot-instructions.md; do
  if [ -e "$f" ]; then
    echo "✗ $f found. Put rules in AGENTS.md instead and delete $f."
    fail=1
  fi
done

# 2. Each tool's skills folder must be a symlink to .agents/skills.
for d in .claude/skills .github/skills .codex/skills; do
  if [ ! -L "$d" ] || [ "$(readlink "$d")" != "../.agents/skills" ]; then
    echo "✗ $d must be a symlink to ../.agents/skills"
    fail=1
  fi
done

# 3. Every skill has a name and description (needed to be discovered).
for s in .agents/skills/*/SKILL.md; do
  if ! grep -q '^name:' "$s" || ! grep -q '^description:' "$s"; then
    echo "✗ $s is missing name: or description:"
    fail=1
  fi
done

# 4. Keep the root AGENTS.md short.
lines=$(wc -l < AGENTS.md)
if [ "$lines" -gt 100 ]; then
  echo "✗ AGENTS.md has $lines lines (max 100). Move details to docs/ or a folder AGENTS.md."
  fail=1
fi

# 5. The project workflow must be in the "always" part of AGENTS.md,
#    not only in "open only when needed". Branch rules apply to every change.
if [ -f docs/WORKFLOW.md ]; then
  always=$(sed -n '/^## Before any code change/,/^## /p' AGENTS.md)
  if [ -z "$always" ]; then
    echo "✗ AGENTS.md has no '## Before any code change' section. Copy it from the docs-kit starter AGENTS.md."
    fail=1
  elif ! grep -q 'docs/WORKFLOW.md' <<<"$always"; then
    echo "✗ AGENTS.md '## Before any code change' does not point to docs/WORKFLOW.md."
    fail=1
  fi
  if [ -n "$always" ] && ! grep -qi 'wait for approval' <<<"$always"; then
    echo "✗ AGENTS.md '## Before any code change' has no plan-first rule (send a plan, STOP, wait for approval). Copy it from the docs-kit starter AGENTS.md."
    fail=1
  fi
fi

# Worktrees inside this folder (WORKTREE_ROOT='.worktrees'): their files are copies, skip them.
wt_dirs=$(here=$(pwd -P); git worktree list --porcelain 2>/dev/null | sed -n 's/^worktree //p' |
  while IFS= read -r p; do case "$p" in "$here"/*) printf '%s\n' "${p#"$here"/}" ;; esac; done)
skip_wt() { WT="$wt_dirs" awk 'BEGIN { n = split(ENVIRON["WT"], a, "\n") } { for (i = 1; i <= n; i++) if (a[i] != "" && index($0, a[i] "/") == 1) next; print }'; }

# 6. Every file path that an AGENTS.md names must exist.
#    The AI can only follow a pointer to a file that is there.
#    Skips placeholders (<name>, *), commands (spaces), and code (parentheses).
#    Skips files that a project creates later, on request (AGENTS.md says how).
optional_paths='docs/threat-model.md'
while IFS= read -r agents; do
  grep -o '`[^`]*`' "$agents" | tr -d '`' \
    | grep -E '^(\./)?[A-Za-z0-9_.-]+(/[A-Za-z0-9_.-]+)*/?$' \
    | grep -E '/|\.(md|ya?ml|json|conf|sh)$' \
    | grep -vE '^(origin|refs)/' \
    | grep -vxF "$optional_paths" \
    | sort -u | while IFS= read -r p; do
      if [ ! -e "$p" ]; then echo "✗ $agents names '$p', but it does not exist"; fi
    done
done < <(find . -name AGENTS.md -not -path './node_modules/*' -not -path './vendor/*' | sed 's#^\./##' | skip_wt) > /tmp/check-ai-config.$$ || true
if [ -s /tmp/check-ai-config.$$ ]; then cat /tmp/check-ai-config.$$; fail=1; fi
rm -f /tmp/check-ai-config.$$

# 7. Every folder in docs/ is a kit folder (docs/README.md, .docs-kit-manifest) or a
#    project folder listed in docs/MAP.md. A folder nobody listed is invisible to the
#    next AI session.
if [ -d docs ]; then
  known="flows integrations plans ui product _templates"
  [ -f .docs-kit-manifest ] && known="$known $(grep -v '^#' .docs-kit-manifest | awk '{print $NF}' | sed -n 's#^docs/\([^/]*\)/.*#\1#p' | sort -u | tr '\n' ' ')"
  # Rows of docs/MAP.md, without the commented-out examples.
  [ -f docs/MAP.md ] && known="$known $(awk '{ s = s $0 "\n" } END { while ((i = index(s, "<!--")) > 0) { j = index(substr(s, i), "-->"); if (j == 0) { s = substr(s, 1, i - 1); break }; s = substr(s, 1, i - 1) substr(s, i + j + 2) }; printf "%s", s }' docs/MAP.md | grep -oE '`docs/[^/`]+/?`' | sed -E 's#`docs/([^/`]+)/?`#\1#' | sort -u | tr '\n' ' ')"
  for d in docs/*/; do
    [ -d "$d" ] || continue
    name=$(basename "$d")
    case " $known " in *" $name "*) ;; *)
      echo "✗ docs/$name/ is in neither docs/README.md nor docs/MAP.md. Add a row for it to docs/MAP.md."
      fail=1 ;;
    esac
  done
fi

# 8. A worktree folder inside the project must be ignored by git (warning only).
#    worktree.sh adds it to .git/info/exclude; a folder made another way can miss it.
if [ -f .workflow.conf ]; then
  wt=$(sed -n "s/^WORKTREE_ROOT='\(.*\)'[[:space:]]*\$/\1/p" .workflow.conf | tail -1)
  case "$wt" in
    ''|/*|../*) ;;
    *) wt=${wt#./}; wt=${wt%/}
       if [ -d "$wt" ] && ! git check-ignore -q "$wt/x" 2>/dev/null; then
         echo "! warning: worktree folder $wt/ is inside the project, but git does not ignore it."
         echo "  Add /$wt/ to .gitignore, or git add -A adds the worktrees to your commit."
       fi ;;
  esac
fi

# 9. Each file in .agents/custom/ adds to a skill with the same name (a typo is never read).
for c in .agents/custom/*.md; do
  [ -f "$c" ] || continue
  n=$(basename "$c" .md)
  [ "$n" = README ] && continue
  if [ ! -f ".agents/skills/$n/SKILL.md" ]; then
    echo "✗ $c adds to the skill '$n', but .agents/skills/$n/ does not exist. Check the name."; fail=1
  fi
done

if [ "$fail" -eq 0 ]; then echo "✓ AI config OK"; fi
exit "$fail"
