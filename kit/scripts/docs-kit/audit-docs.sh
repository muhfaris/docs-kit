#!/usr/bin/env bash
# docs-kit: a report on the size and health of this project's docs. It never fails
# and changes nothing. Use it to find what to split, merge, update, or delete, or ask
# the AI for the tidy-docs skill, which runs it and proposes a plan.
#
#   ./scripts/docs-kit/audit-docs.sh [--days 90] [--top 10]
#
# Sections: what every AI session loads, the biggest docs, docs that grow fast,
# headings in more than one doc, docs older than their code (.docs-map), docs with
# only template text, and old writing alerts (if Vale is installed).
# Sizes in tokens are estimates: bytes / 4.
set -uo pipefail

days=90; top=10
while [ $# -gt 0 ]; do
  case "$1" in
    --days) days="$2"; shift 2 ;;
    --top) top="$2"; shift 2 ;;
    *) echo "audit-docs: unknown option $1" >&2; exit 2 ;;
  esac
done
git rev-parse --git-dir >/dev/null 2>&1 || { echo "audit-docs: not in a git repository" >&2; exit 2; }

max_kb=""
[ -f .workflow.conf ] && max_kb=$(sed -n "s/^DOC_MAX_KB='\([0-9]*\)'.*/\1/p" .workflow.conf | tail -1)
max_kb=${max_kb:-8}
tok() { echo $(( $(wc -c <"$1") / 4 )); }
kit_files=$( [ -f .docs-kit-manifest ] && grep -v '^#' .docs-kit-manifest | awk '{print $NF}' )
is_kit() { grep -qxF "$1" <<<"$kit_files"; }

# This project's docs (tracked, so worktrees and untracked files are not counted).
docs=$(git ls-files -- 'AGENTS.md' '*/AGENTS.md' 'docs/*.md' '.agents/skills/*/SKILL.md' |
  grep -vE '^docs/(plans/archive|_templates)/' | while IFS= read -r f; do
    case "$f" in .agents/skills/*/*) d=${f#.agents/skills/}; [ -f ".agents/skills/${d%%/*}/UPSTREAM.md" ] && continue ;; esac
    is_kit "$f" || echo "$f"
  done)

echo "docs-kit audit ($(date +%Y-%m-%d)). Limit for one doc: $max_kb KB (DOC_MAX_KB)."

echo
echo "== 1. Loaded in every AI session"
total=0
if [ -f AGENTS.md ]; then t=$(tok AGENTS.md); total=$((total + t)); printf '  %6d tokens  AGENTS.md (%d lines, max 100)\n' "$t" "$(wc -l <AGENTS.md)"; fi
desc=0; n=0; byname=0
for s in .agents/skills/*/SKILL.md; do
  [ -f "$s" ] || continue
  n=$((n + 1))
  if grep -q '^disable-model-invocation:[[:space:]]*true' "$s"; then byname=$((byname + 1)); fi
  d=$(sed -n 's/^description:[[:space:]]*//p' "$s" | head -1); desc=$((desc + ${#d} / 4))
done
total=$((total + desc))
printf '  %6d tokens  descriptions of %d skills (%d only when called by name)\n' "$desc" "$n" "$byname"
printf '  %6d tokens  in total\n' "$total"
sub=$(git ls-files -- '*/AGENTS.md')
if [ -n "$sub" ]; then
  echo "  Folder AGENTS.md (loaded when work is in that folder):"
  for f in $sub; do printf '  %6d tokens  %s\n' "$(tok "$f")" "$f"; done
fi

echo
echo "== 2. Biggest docs (top $top)"
for f in $docs; do [ -f "$f" ] && printf '%d %s\n' "$(wc -c <"$f")" "$f"; done | sort -rn | head -n "$top" |
  while read -r b f; do
    kb=$(( (b + 1023) / 1024 )); mark=""; [ "$kb" -gt "$max_kb" ] && mark="  ← over $max_kb KB: split it"
    printf '  %4d KB  %6d tokens  %s%s\n' "$kb" $((b / 4)) "$f" "$mark"
  done

echo
echo "== 3. Grew most in the last $days days (top $top)"
old=$(git rev-list -1 --before="$days days ago" HEAD 2>/dev/null || true)
if [ -z "$old" ]; then
  echo "  (the history is shorter than $days days: every doc is new)"
else
  for f in $docs; do
    [ -f "$f" ] || continue
    now=$(wc -c <"$f"); was=$(git cat-file -s "$old:$f" 2>/dev/null || echo 0)
    [ "$now" -gt "$was" ] && printf '%d %d %d %s\n' $((now - was)) "$was" "$now" "$f"
  done | sort -rn | head -n "$top" | while read -r g was now f; do
    printf '  +%4d KB  (%d → %d KB)  %s\n' $((g / 1024)) $((was / 1024)) $((now / 1024)) "$f"
  done
fi

echo
echo "== 4. The same heading in more than one doc (maybe the same topic twice)"
# Template headings repeat on purpose: skip them.
tmpl=$(cat docs/_templates/*.md 2>/dev/null | sed -n 's/^##*[[:space:]]*//p' | tr '[:upper:]' '[:lower:]' | sort -u)
dups=$(for f in $docs; do
    case "$f" in docs/*) ;; *) continue ;; esac
    [ -f "$f" ] && sed -n 's/^##*[[:space:]]*//p' "$f" | tr '[:upper:]' '[:lower:]' | sort -u | sed "s#\$#\t$f#"
  done |
  T="$tmpl" awk -F'\t' 'BEGIN { n = split(ENVIRON["T"], a, "\n"); for (i = 1; i <= n; i++) skip[a[i]] = 1 }
    !($1 in skip) && length($1) > 3 { c[$1]++; w[$1] = w[$1] "  " $2 }
    END { for (h in c) if (c[h] > 1) print "  \"" h "\":" w[h] }' | sort | head -n "$top")
[ -n "$dups" ] && echo "$dups" || echo "  none"

echo
echo "== 5. Docs older than their code (.docs-map)"
if [ ! -f .docs-map ]; then
  echo "  (no .docs-map)"
else
  found=0
  while IFS= read -r line || [ -n "$line" ]; do
    case "$line" in ''|'#'*) continue ;; esac
    code="${line%% :: *}"; rest="${line#* :: }"; doc="${rest%% :: *}"
    dfiles=$(git ls-files | grep -E "$doc" || true)
    [ -n "$dfiles" ] || continue
    # shellcheck disable=SC2086
    last=$(git log -1 --format=%ct -- $dfiles 2>/dev/null)
    [ -n "$last" ] || continue
    n=$(git log --since="@$last" --format='%H' --name-only | awk -v re="$code" '/^[0-9a-f]{40}$/ { h = $0; next } $0 ~ re { c[h] = 1 } END { print length(c) }')
    if [ "${n:-0}" -ge 5 ]; then
      printf '  %3d commits to %s since %s last changed\n' "$n" "$code" "$(echo "$dfiles" | head -1)"; found=1
    fi
  done < .docs-map
  [ "$found" -eq 1 ] || echo "  none (no doc has 5 or more code commits after its last change)"
fi

echo
echo "== 6. Docs with only headings, comments, or template text"
found=0
for f in $docs; do
  case "$f" in docs/*) ;; *) continue ;; esac
  [ -f "$f" ] || continue
  c=$(awk '/<!--/ { inc = 1 } { line = $0 } inc { if (line ~ /-->/) inc = 0; next }
    line ~ /^[[:space:]]*$/ || line ~ /^#/ || line ~ /^[|:-][-|: ]*$/ || line ~ /^[-*][[:space:]]*$/ { next } { n++ } END { print n + 0 }' "$f")
  if [ "$c" -lt 1 ]; then echo "  $f"; found=1; fi
done
[ "$found" -eq 1 ] || echo "  none"

echo
echo "== 7. Writing alerts in existing docs (top $top)"
if ! command -v vale >/dev/null 2>&1; then
  echo "  (Vale not installed)"
else
  files=$(./scripts/docs-kit/check-writing.sh --all --list 2>/dev/null)
  if [ -z "$files" ]; then echo "  none"; else
    # shellcheck disable=SC2086
    vale --output=line $files 2>/dev/null | sed -E "s#^$(pwd -P)/##; s#^$PWD/##" |
      awk -F: '/^[^:]+:[0-9]+:[0-9]+:/ { c[$1]++ } END { for (f in c) print c[f], f }' | sort -rn | head -n "$top" |
      while read -r c f; do printf '  %4d  %s\n' "$c" "$f"; done
  fi
fi

echo
echo "Next: ask the AI \"tidy the docs\" (/tidy-docs). It proposes a plan from this report and waits for approval."
exit 0
