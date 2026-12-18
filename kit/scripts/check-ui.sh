#!/usr/bin/env bash
# docs-kit: keeps the UI on the design system.
#   1. Every active mockup links the tokens file and has no raw colors.
#   2. New lines in app code (UI_SRC) have no raw colors: use the tokens.
# Only lines added on this branch are checked, so old code does not block you.
# Skips when UI_TOKENS_FILE is empty (a project without UI).
set -euo pipefail

get() { [ -f .workflow.conf ] && sed -n "s/^$1='\(.*\)'[[:space:]]*$/\1/p" .workflow.conf | tail -1 || true; }
TOKENS=$(get UI_TOKENS_FILE)
SRC=$(get UI_SRC)
[ -n "$TOKENS" ] || { echo "check-ui: no UI_TOKENS_FILE, skipping"; exit 0; }

fail=0
err() { echo "✗ $*"; fail=1; }
warn() { echo "! $*"; }
COLOR_RE='#[0-9a-fA-F]{3,8}\b|rgba?\(|hsla?\(|oklch\('
strip_comments() { sed -e 's/<!--.*-->//g' -e 's#/\*.*\*/##g'; }

[ -f "$TOKENS" ] || err "tokens file $TOKENS does not exist (run the design-system skill)"
[ -f docs/ui/design-system.md ] || err "docs/ui/design-system.md does not exist (run the design-system skill)"

# 1. Mockups of active plans.
tokname=$(basename "$TOKENS")
for m in $(find docs/plans -mindepth 2 -maxdepth 2 -name '*.html' -not -path 'docs/plans/archive/*' 2>/dev/null | sort); do
  grep -qE "<link[^>]+href=\"[^\"]*$tokname\"" "$m" || err "$m does not link the tokens file ($tokname)"
  body=$(strip_comments < "$m" | grep -v '<link')
  if grep -qE "$COLOR_RE" <<<"$body"; then
    err "$m has raw colors: $(grep -oE "$COLOR_RE" <<<"$body" | sort -u | head -5 | tr '\n' ' ')→ use var(--...) from $tokname"
  fi
  px=$(grep -oE '\b([2-9]|[1-9][0-9]+)px\b' <<<"$body" | sort -u | head -5 | tr '\n' ' ')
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

if [ "$fail" -eq 0 ]; then echo "✓ UI follows the design system"; fi
exit "$fail"
