#!/usr/bin/env bash
# docs-kit: known vulnerabilities in this project's dependencies, with the audit tool
# of each ecosystem that the project uses. A warning only: it never fails, except with --strict.
#
#   ./scripts/docs-kit/check-deps.sh            run each tool that is installed
#   ./scripts/docs-kit/check-deps.sh --strict   exit 1 when a tool reports a vulnerability
#
# Tools (only when installed; most need the network for their advisory database):
#   go.mod             govulncheck ./...          go install golang.org/x/vuln/cmd/govulncheck@latest
#   package-lock.json  npm audit --omit=dev       (comes with npm)
#   pnpm-lock.yaml     pnpm audit --prod          (comes with pnpm)
#   yarn.lock          yarn npm audit / yarn audit (comes with yarn)
#   requirements*.txt, pyproject.toml, poetry.lock   pip-audit   pip install pip-audit
#   Cargo.lock         cargo audit                cargo install cargo-audit
#   Gemfile.lock       bundle-audit check --update   gem install bundler-audit
#   composer.lock      composer audit             (comes with composer 2.4+)
# Run it when a dependency is added or updated, and before a release.
set -uo pipefail

strict=no
for a in "$@"; do
  case "$a" in --strict) strict=yes ;; *) sed -n '2,19p' "$0"; exit 2 ;; esac
done

found=0; vuln=0; ran=0; failed=0
# Output that means the tool could not check (no network, no database), not "vulnerable".
tool_error='ENOTFOUND|ECONNREFUSED|ETIMEDOUT|EAI_AGAIN|getaddrinfo|audit endpoint returned an error|could not (fetch|connect|resolve)|connection (refused|reset)|network is unreachable|failed to fetch|no such host|dial tcp|unable to (fetch|access|resolve)|ConnectionError|Temporary failure in name resolution'
run() {  # name, command...
  local name="$1"; shift
  ran=$((ran + 1))
  echo "== $name: $*"
  local out st
  out=$("$@" 2>&1); st=$?
  printf '%s\n' "$out" | tail -40 | sed 's/^/   /'
  if [ "$st" -ne 0 ] && grep -qiE -- "$tool_error" <<<"$out"; then
    failed=$((failed + 1)); echo "   – $name could not check (network or tool error). Try again with network access."
  elif [ "$st" -ne 0 ]; then
    vuln=$((vuln + 1)); echo "   ! $name reports problems (exit $st)."
  else
    echo "   ✓ $name: no known vulnerabilities"
  fi
}
missing() { echo "– $1 found, but $2 is not installed. Install: $3"; }

if [ -f go.mod ]; then
  found=1
  if command -v govulncheck >/dev/null 2>&1; then run govulncheck govulncheck ./...
  else missing go.mod govulncheck "go install golang.org/x/vuln/cmd/govulncheck@latest"; fi
fi
if [ -f package-lock.json ]; then
  found=1
  if command -v npm >/dev/null 2>&1; then run "npm audit" npm audit --omit=dev --audit-level=high
  else missing package-lock.json npm "https://nodejs.org"; fi
fi
if [ -f pnpm-lock.yaml ]; then
  found=1
  if command -v pnpm >/dev/null 2>&1; then run "pnpm audit" pnpm audit --prod --audit-level high
  else missing pnpm-lock.yaml pnpm "npm install -g pnpm"; fi
fi
if [ -f yarn.lock ]; then
  found=1
  if command -v yarn >/dev/null 2>&1; then
    case "$(yarn --version 2>/dev/null)" in
      1.*) run "yarn audit" yarn audit --groups dependencies --level high ;;
      *) run "yarn npm audit" yarn npm audit --environment production --severity high ;;
    esac
  else missing yarn.lock yarn "npm install -g yarn"; fi
fi
py=""
for f in requirements.txt requirements/*.txt; do [ -f "$f" ] && py="$py -r $f"; done
if [ -n "$py" ] || [ -f pyproject.toml ] || [ -f poetry.lock ]; then
  found=1
  if command -v pip-audit >/dev/null 2>&1; then
    # shellcheck disable=SC2086
    if [ -n "$py" ]; then run pip-audit pip-audit $py; else run pip-audit pip-audit .; fi
  else missing "a Python project" pip-audit "pip install pip-audit"; fi
fi
if [ -f Cargo.lock ]; then
  found=1
  if command -v cargo-audit >/dev/null 2>&1 || cargo audit --version >/dev/null 2>&1; then run "cargo audit" cargo audit
  else missing Cargo.lock cargo-audit "cargo install cargo-audit"; fi
fi
if [ -f Gemfile.lock ]; then
  found=1
  if command -v bundle-audit >/dev/null 2>&1; then run bundle-audit bundle-audit check --update
  else missing Gemfile.lock bundle-audit "gem install bundler-audit"; fi
fi
if [ -f composer.lock ]; then
  found=1
  if command -v composer >/dev/null 2>&1; then run "composer audit" composer audit --no-dev
  else missing composer.lock composer "https://getcomposer.org"; fi
fi

if [ "$found" -eq 0 ]; then echo "check-deps: no dependency lock file found, nothing to check"; exit 0; fi
if [ "$ran" -eq 0 ]; then echo "check-deps: no audit tool installed (see above)"; exit 0; fi
[ "$failed" -gt 0 ] && echo "check-deps: $failed tool(s) could not check (see above)."
if [ "$vuln" -gt 0 ]; then
  echo "check-deps: $vuln tool(s) report problems (warning). Update the package, or write in the plan why not."
  [ "$strict" = yes ] && exit 1
elif [ "$failed" -lt "$ran" ]; then
  echo "✓ check-deps: no known vulnerabilities"
fi
exit 0
