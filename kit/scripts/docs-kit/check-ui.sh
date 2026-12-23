#!/usr/bin/env bash
# docs-kit: keeps the UI on the design system.
#   1. Every active mockup links the tokens file and has no raw colors.
#   2. New lines in app code (UI_SRC) have no raw colors: use the tokens.
#   3. A revamp (docs/ui/revamp.md): the files of each "new" screen use only tokens
#      that the new tokens file defines, and no raw colors (whole files).
#      "in-progress" screens get the same check as warnings.
# Only lines added on this branch are checked, so old code does not block you.
# Skips when UI_TOKENS_FILE is empty (a project without UI).
set -euo pipefail

get() { [ -f .workflow.conf ] && sed -n "s/^$1='\(.*\)'[[:space:]]*$/\1/p" .workflow.conf | tail -1 || true; }
TOKENS=$(get UI_TOKENS_FILE)
SRC=$(get UI_SRC)
fail=0
err() { echo "✗ $*"; fail=1; }
warn() { echo "! $*"; }

# 0. Previews (native apps): a proposed screen that the AI built for the developer to see,
#    marked by "__preview__" in its path or "docs-kit:preview" in the file. They must not
#    reach a long-lived branch: an error on an MR/PR to one, a warning before that.
previews=$( { git ls-files; git ls-files --others --exclude-standard; } 2>/dev/null | sort -u |
  while IFS= read -r f; do
    case "$f" in docs/*|scripts/docs-kit/*|.agents/*|node_modules/*) continue ;; esac
    [ -f "$f" ] || continue
    case "$f" in *__preview__*) echo "$f"; continue ;; esac
    grep -qs 'docs-kit:preview' "$f" && echo "$f"
  done || true)
if [ -n "$previews" ]; then
  TARGET="${CI_MERGE_REQUEST_TARGET_BRANCH_NAME:-${GITHUB_BASE_REF:-${TARGET:-}}}"
  long=$(get LONG_LIVED_BRANCHES); [ -n "$long" ] || long="main master"
  to_long=no
  for b in $long; do [ "$b" = "$TARGET" ] && to_long=yes; done
  if [ "$to_long" = yes ]; then
    err "preview files go to '$TARGET'. Remove them first (the plan moves each preview into its real screen):"
  else
    warn "preview files (remove them before the MR to a long-lived branch):"
  fi
  printf '    %s\n' $previews
fi

if [ -z "$TOKENS" ]; then
  echo "check-ui: no UI_TOKENS_FILE, skipping the design system checks"
  [ "$fail" -eq 0 ] || exit 1
  exit 0
fi
COLOR_RE='#[0-9a-fA-F]{3,8}\b|rgba?\(|hsla?\(|oklch\('
strip_comments() { sed -e 's/<!--.*-->//g' -e 's#/\*.*\*/##g'; }

[ -f "$TOKENS" ] || err "tokens file $TOKENS does not exist (run the design-system skill)"
[ -f docs/ui/design-system.md ] || err "docs/ui/design-system.md does not exist (run the design-system skill)"

# 1. Mockups of active plans.
#    Tokens in CSS: the mockup links the tokens file. Tokens in code (TypeScript, Dart,
#    Kotlin, Swift): the mockup copies the values into one <style data-tokens-from=...> block.
tokname=$(basename "$TOKENS")
case "$TOKENS" in *.css|*.scss|*.sass|*.less) css_tokens=yes ;; *) css_tokens=no ;; esac
for m in $(find docs/plans -mindepth 2 -maxdepth 2 -name '*.html' -not -path 'docs/plans/archive/*' 2>/dev/null | sort); do
  if [ "$css_tokens" = yes ]; then
    grep -qE "<link[^>]+href=\"[^\"]*$tokname\"" "$m" || err "$m does not link the tokens file ($tokname)"
  else
    grep -qE "<style[^>]+data-tokens-from=" "$m" || err "$m has no <style data-tokens-from=\"$TOKENS\"> block with the theme values"
  fi
  body=$(awk '/<style[^>]*data-tokens-from=/ { skip = 1 } !skip { print } skip && /<\/style>/ { skip = 0 }' "$m" | strip_comments | grep -v '<link' || true)
  if grep -qE "$COLOR_RE" <<<"$body"; then
    err "$m has raw colors: $(grep -oE "$COLOR_RE" <<<"$body" | sort -u | head -5 | tr '\n' ' ')→ use var(--...) from $tokname"
  fi
  px=$(grep -oE '\b([2-9]|[1-9][0-9]+)px\b' <<<"$body" | sort -u | head -5 | tr '\n' ' ' || true)
  [ -z "$px" ] || warn "$m has raw sizes: $px→ prefer spacing and size tokens"
done

# 2. New lines in app code.
if [ -n "$SRC" ]; then
  BASE="${CI_MERGE_REQUEST_DIFF_BASE_SHA:-${BASE:-${GITHUB_BASE_REF:+origin/$GITHUB_BASE_REF}}}"
  BASE="${BASE:-origin/main}"
  if git rev-parse --verify -q "$BASE" >/dev/null 2>&1; then
    added=$( { git diff -U0 "$BASE"...HEAD -- "$SRC"; git diff -U0 -- "$SRC"; git diff -U0 --cached -- "$SRC"; } \
      | awk -v tok="$TOKENS" '
          /^\+\+\+ /{f=substr($0,7); skip=(f==tok || f ~ /\.(test|spec|stories)\.[jt]sx?$/ || f !~ /\.(css|scss|tsx|jsx|ts|js)$/); next}
          /^\+/ && !skip {print f": "substr($0,2)}'
      # New files that git does not track yet: every line is new.
      for f in $(git ls-files --others --exclude-standard -- "$SRC" | grep -E '\.(css|scss|tsx|jsx|ts|js)$' \
                 | grep -vE '\.(test|spec|stories)\.[jt]sx?$' || true); do
        [ "$f" = "$TOKENS" ] || sed "s|^|$f: |" "$f"
      done)
    # Ignore var(--...) (a fallback inside var() is fine), then look for raw colors.
    # Print the original line.
    hits=$(while IFS= read -r line; do
      sed -E 's/var\(--[^)]*\)//g' <<<"$line" | grep -qE "$COLOR_RE" && printf '%s\n' "$line"
    done <<<"$added" || true)
    if [ -n "$hits" ]; then
      err "new raw colors in app code (use the tokens in $TOKENS):"
      printf '%s\n' "$hits" | head -10 | sed 's/^/    /'
    fi
  else
    echo "check-ui: base $BASE not found, skipping the app code check"
  fi
fi

# 3. Revamp: migrated screens use the new tokens only.
if [ -f docs/ui/revamp.md ] && [ -f "$TOKENS" ]; then
  defined=$(grep -oE -- '--[A-Za-z0-9_-]+[[:space:]]*:' "$TOKENS" | sed -E 's/[[:space:]]*:$//' | sort -u || true)
  all_files=$( { git ls-files; git ls-files --others --exclude-standard; } | grep -E '\.(css|scss|tsx|jsx|ts|js|vue|svelte|html)$' | sort -u)
  # Rows of the Screens table (comments removed): | Screen | `glob` `glob` | status | plan |
  rows=$(awk '{ s = s $0 "\n" } END { while ((i = index(s, "<!--")) > 0) { j = index(substr(s, i), "-->"); if (j == 0) { s = substr(s, 1, i - 1); break }; s = substr(s, 1, i - 1) substr(s, i + j + 2) }; printf "%s", s }' docs/ui/revamp.md |
    awk -F'|' 'NF >= 5 { st = $4; gsub(/[ \t`]/, "", st); if (st == "new" || st == "in-progress") print st "|" $2 "|" $3 }')
  while IFS='|' read -r st screen globs; do
    [ -n "$st" ] || continue
    screen=$(sed -E 's/^[[:space:]]+|[[:space:]]+$//g' <<<"$screen")
    pats=$(grep -oE '`[^`]+`' <<<"$globs" | tr -d '`' || true)
    [ -n "$pats" ] || { warn "revamp: screen '$screen' has no paths in docs/ui/revamp.md"; continue; }
    files=""
    while IFS= read -r f; do
      [ -n "$f" ] || continue
      [ "$f" = "$TOKENS" ] && continue
      for g in $pats; do
        # shellcheck disable=SC2053
        if [[ "$f" == $g ]]; then files="$files $f"; break; fi
      done
    done <<<"$all_files"
    [ -n "$files" ] || { warn "revamp: no files match the paths of screen '$screen'"; continue; }
    problems=""
    for f in $files; do
      unknown=$(grep -oE 'var\(--[A-Za-z0-9_-]+' "$f" | sed 's/^var(//' | sort -u | comm -23 - <(printf '%s\n' "$defined") | tr '\n' ' ' || true)
      [ -n "$unknown" ] && problems="$problems\n    $f: tokens not in $TOKENS: $unknown"
      raw=$(strip_comments < "$f" | sed -E 's/var\(--[^)]*\)//g' | grep -oE "$COLOR_RE" | sort -u | head -5 | tr '\n' ' ' || true)
      [ -n "$raw" ] && problems="$problems\n    $f: raw colors: $raw"
    done
    if [ -n "$problems" ]; then
      if [ "$st" = new ]; then err "revamp: screen '$screen' is \"new\" but uses old tokens or raw colors:"
      else warn "revamp: screen '$screen' (in-progress) still uses old tokens or raw colors:"; fi
      printf '%b\n' "${problems#\\n}" | sed '/^$/d'
    fi
  done <<<"$rows"
fi

if [ "$fail" -eq 0 ]; then echo "✓ UI follows the design system"; fi
exit "$fail"
