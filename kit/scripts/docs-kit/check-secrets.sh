#!/usr/bin/env bash
# docs-kit: secrets (keys, tokens, passwords) in the lines added on this branch.
# A warning only: it never fails, except with --strict.
#
#   ./scripts/docs-kit/check-secrets.sh            lines added since BASE, plus uncommitted and new files
#   ./scripts/docs-kit/check-secrets.sh --all      every tracked file
#   ./scripts/docs-kit/check-secrets.sh --strict   exit 1 when a likely secret is found
#
# BASE: CI_MERGE_REQUEST_DIFF_BASE_SHA, BASE, origin/<GITHUB_BASE_REF>, else origin/main.
# The output masks each value: it is safe in CI logs.
# Uses gitleaks too, when it is installed (https://github.com/gitleaks/gitleaks).
#
# Not a secret (test data, examples)? Either:
#   - put `docs-kit:allow-secret` in a comment on that line, or
#   - add a line to .secrets-allow: a path glob (tests/fixtures/*), or regex:<pattern>.
# A secret that was pushed is no longer secret: rotate it. Removing the line is not enough.
set -uo pipefail

mode=changed; strict=no
for a in "$@"; do
  case "$a" in
    --all) mode=all ;;
    --strict) strict=yes ;;
    *) sed -n '2,20p' "$0"; exit 2 ;;
  esac
done
git rev-parse --git-dir >/dev/null 2>&1 || { echo "check-secrets: not in a git repository"; exit 0; }

# Likely secrets: name<TAB>regex (grep -E).
likely='private key	-----BEGIN ([A-Z]+ )?PRIVATE KEY
AWS access key	(AKIA|ASIA)[0-9A-Z]{16}
GitHub token	(ghp|gho|ghu|ghs|ghr)_[A-Za-z0-9]{36}|github_pat_[A-Za-z0-9_]{60,}
GitLab token	glpat-[A-Za-z0-9_-]{20,}
Slack token	xox[abposr]-[A-Za-z0-9-]{10,}
Slack webhook	hooks\.slack\.com/services/T[A-Za-z0-9]+/B[A-Za-z0-9]+/[A-Za-z0-9]+
Stripe live key	(sk|rk)_live_[0-9A-Za-z]{20,}
Google API key	AIza[0-9A-Za-z_-]{35}
Anthropic key	sk-ant-[A-Za-z0-9_-]{20,}
OpenAI key	sk-(proj-)?[A-Za-z0-9_-]{32,}
JSON web token	eyJ[A-Za-z0-9_-]{10,}\.eyJ[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}
URL with password	[a-z][a-z0-9+.-]*://[^/:@[:space:]"'"'"']+:[^/@[:space:]"'"'"']{3,}@'
# Maybe secrets: a secret-like name set to a literal value.
maybe='(password|passwd|pwd|secret|api[_-]?key|apikey|access[_-]?key|auth[_-]?token|token|client[_-]?secret)["'"'"']?[[:space:]]*[:=][[:space:]]*["'"'"'][^"'"'"'[:space:]]{8,}["'"'"']'
# Values that are clearly placeholders.
placeholder='changeme|change_me|example|dummy|placeholder|your[_-]|xxxx|\*\*\*\*|<[^>]*>|\$\{|\{\{|process\.env|os\.getenv|os\.environ|getenv\(|env\(|test|fake|sample'
# File names that usually hold secrets.
secret_files='(^|/)(\.env(\.[a-z]+)?|id_rsa|id_ed25519|.*\.pem|.*\.p12|.*\.pfx|.*\.key|credentials\.json|service-account.*\.json)$'
not_secret_files='\.env\.(example|sample|template|dist)$|\.pub$'

# One pattern for a first, fast pass: only lines that match it are checked one by one.
any_re="$(cut -f2 <<<"$likely" | paste -sd'|' -)|$maybe"

allow_globs=""; allow_regex=""
if [ -f .secrets-allow ]; then
  while IFS= read -r l || [ -n "$l" ]; do
    case "$l" in ''|'#'*) ;; regex:*) allow_regex="${allow_regex:+$allow_regex|}${l#regex:}" ;; *) allow_globs="$allow_globs $l" ;; esac
  done < .secrets-allow
fi
allowed_path() {
  local g d
  # Add-on skills (third-party, with UPSTREAM.md) hold example strings, not secrets.
  case "$1" in .agents/skills/*/*) d=${1#.agents/skills/}; [ -f ".agents/skills/${d%%/*}/UPSTREAM.md" ] && return 0 ;; esac
  for g in $allow_globs; do
    # shellcheck disable=SC2254
    case "$1" in $g) return 0 ;; esac
  done
  return 1
}

# Added lines as: path<TAB>line<TAB>text
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
added_from_diff() {  # git diff output with -U0 → path, new line number, text
  awk '
    /^\+\+\+ / { f = substr($0, 5); sub(/^b\//, "", f); next }
    /^@@ / { split($3, a, ","); n = substr(a[1], 2) + 0; next }
    /^\+/ { if (f != "/dev/null") printf "%s\t%d\t%s\n", f, n, substr($0, 2); n++; next }
  '
}
if [ "$mode" = all ]; then
  git ls-files -z | xargs -0 grep -I -n -H -iE -- "$any_re" 2>/dev/null | awk -F: '{ f = $1; l = $2; sub(/^[^:]*:[^:]*:/, ""); printf "%s\t%s\t%s\n", f, l, $0 }' > "$tmp/added"
  git ls-files > "$tmp/files"
else
  BASE="${CI_MERGE_REQUEST_DIFF_BASE_SHA:-${BASE:-${GITHUB_BASE_REF:+origin/$GITHUB_BASE_REF}}}"
  BASE="${BASE:-origin/main}"
  if ! git rev-parse --verify -q "$BASE" >/dev/null 2>&1; then
    echo "check-secrets: base $BASE not found. Use --all, or set BASE=<branch>."; exit 0
  fi
  mb=$(git merge-base "$BASE" HEAD 2>/dev/null || echo "$BASE")
  # Committed and uncommitted changes against the merge base, in one diff.
  git diff -U0 --no-color --diff-filter=AM "$mb" -- . | added_from_diff | grep -iE -- "$any_re" > "$tmp/added"
  git ls-files --others --exclude-standard | while IFS= read -r f; do
    [ -f "$f" ] && grep -I -n -H -iE -- "$any_re" "$f" 2>/dev/null | awk -F: '{ f = $1; l = $2; sub(/^[^:]*:[^:]*:/, ""); printf "%s\t%s\t%s\n", f, l, $0 }'
  done >> "$tmp/added"
  { git diff --name-only --diff-filter=A "$mb"; git ls-files --others --exclude-standard; } | sort -u > "$tmp/files"
fi

mask() {  # keep the first 4 characters of the match
  awk -v m="$1" 'BEGIN { if (length(m) <= 6) print "****"; else print substr(m, 1, 4) "****" }'
}
n_likely=0; n_maybe=0
report() {  # level path line kind match
  local m; m=$(mask "$5")
  printf '%s %s:%s  %s: %s\n' "$1" "$2" "$3" "$4" "$m"
}

while IFS="$(printf '\t')" read -r f ln text; do
  [ -n "$f" ] || continue
  allowed_path "$f" && continue
  case "$text" in *docs-kit:allow-secret*) continue ;; esac
  if [ -n "$allow_regex" ] && grep -qE -- "$allow_regex" <<<"$text"; then continue; fi
  hit=no
  while IFS="$(printf '\t')" read -r kind re; do
    m=$(grep -oE -- "$re" <<<"$text" | head -1)
    if [ -n "$m" ]; then
      report "✗" "$f" "$ln" "$kind" "$m"; n_likely=$((n_likely + 1)); hit=yes; break
    fi
  done <<<"$likely"
  [ "$hit" = yes ] && continue
  m=$(grep -oiE -- "$maybe" <<<"$text" | head -1)
  if [ -n "$m" ] && ! grep -qiE -- "$placeholder" <<<"$m"; then
    v=$(sed -E 's/^[^:=]*[:=][[:space:]]*["'"'"']//' <<<"$m")
    report "!" "$f" "$ln" "maybe a secret ($(grep -oiE '^[a-z_-]+' <<<"$m"))" "$v"; n_maybe=$((n_maybe + 1))
  fi
done < "$tmp/added"

while IFS= read -r f; do
  [ -n "$f" ] || continue
  allowed_path "$f" && continue
  if grep -qE -- "$secret_files" <<<"$f" && ! grep -qE -- "$not_secret_files" <<<"$f"; then
    printf '✗ %s  a file that usually holds secrets. Add it to .gitignore.\n' "$f"; n_likely=$((n_likely + 1))
  fi
done < "$tmp/files"

if command -v gitleaks >/dev/null 2>&1; then
  if [ "$mode" = all ]; then out=$(gitleaks detect --no-banner --redact --source . 2>&1)
  else out=$(gitleaks detect --no-banner --redact --source . --log-opts="$mb..HEAD" 2>&1); fi
  if [ $? -ne 0 ]; then
    echo "! gitleaks found more (values redacted):"; printf '%s\n' "$out" | grep -E 'Finding|Secret|RuleID|File|Line|leaks found' | sed 's/^/    /' | head -40
    n_likely=$((n_likely + 1))
  fi
fi

if [ $((n_likely + n_maybe)) -eq 0 ]; then
  echo "✓ check-secrets: no secrets in the $( [ "$mode" = all ] && echo "tracked files" || echo "added lines")"; exit 0
fi
echo "check-secrets: $n_likely likely, $n_maybe maybe (warning; ✗ = likely, ! = maybe)."
echo "  Move each secret to the environment or the secret store. A pushed secret is not secret any more: rotate it."
echo "  Not a secret (test data)? Add \`docs-kit:allow-secret\` to the line, or a path to .secrets-allow."
[ "$strict" = yes ] && [ "$n_likely" -gt 0 ] && exit 1
exit 0
