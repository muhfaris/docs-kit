#!/usr/bin/env bash
# docs-kit: a cheap map of an existing codebase, for the backfill-docs skill.
# It reads files with grep and git; it changes nothing. Built for Go and
# Next.js/TypeScript; most sections also work for other languages.
#
#   ./scripts/docs-kit/code-map.sh                  every section
#   ./scripts/docs-kit/code-map.sh <section> ...    only these sections
#   ./scripts/docs-kit/code-map.sh --path <dir>     only one area (for batches)
#   ./scripts/docs-kit/code-map.sh --full           no line limit per section
#
# Sections:
#   areas      folders, file counts, languages (to split the work into batches)
#   entry      HTTP routes, gRPC services, Next.js pages and API routes, server actions, main()
#   jobs       scheduled jobs (cron, tickers, Kubernetes CronJobs)
#   messaging  queue and topic consumers and publishers
#   outgoing   hosts called, HTTP client use per file, environment variables
#   data       migrations and tables
#   contracts  OpenAPI, proto, JSON schema, GraphQL, Avro files
#   docs       existing docs (README, ADR, docs folders)
#   tests      test files per area, and test names (they often state business rules)
#   notes      TODO, FIXME, HACK, NOTE, "do not" comments (pitfall candidates)
#   git        branch prefixes, merge targets, cherry-picks, commit styles, reverts, hot files
set -uo pipefail

LIMIT=40; ONLY_PATH="."; sections=()
while [ $# -gt 0 ]; do
  case "$1" in
    --full) LIMIT=100000; shift ;;
    --path) ONLY_PATH="${2%/}"; shift 2 ;;
    -h|--help) sed -n '2,24p' "$0"; exit 0 ;;
    *) sections+=("$1"); shift ;;
  esac
done
[ ${#sections[@]} -gt 0 ] || sections=(areas entry jobs messaging outgoing data contracts docs tests notes git)

root=$(git rev-parse --show-toplevel 2>/dev/null || pwd); cd "$root"

# Source files: tracked and untracked-but-not-ignored, without vendored or generated code.
all_files() {
  if git rev-parse --git-dir >/dev/null 2>&1; then
    git ls-files --cached --others --exclude-standard -- "$ONLY_PATH"
  else
    find "$ONLY_PATH" -type f | sed 's#^\./##'
  fi | grep -vE '(^|/)(node_modules|vendor|\.next|dist|build|coverage|\.git|\.ui-shots)/' \
     | grep -vE '\.pb(\.gw)?\.go$|_gen\.go$|\.min\.js$|\.lock$|-lock\.json$'
}
FILES=$(all_files)
by_ext() { printf '%s\n' "$FILES" | grep -E "$1" || true; }
GO=$(by_ext '\.go$'); TS=$(by_ext '\.(ts|tsx|js|jsx|mjs|cjs)$'); CODE=$(by_ext '\.(go|ts|tsx|js|jsx|mjs|cjs|py|java|kt|rb|php|cs|rs)$')
# The same lists without tests: entry points, calls, and notes come from real code only.
TEST_RE='_test\.go$|\.(test|spec)\.[cm]?[jt]sx?$|(^|/)(__tests__|tests?|e2e|testdata|fixtures?|mocks?)/'
notest() { printf '%s\n' "$1" | grep -vE "$TEST_RE" || true; }
GO_SRC=$(notest "$GO"); TS_SRC=$(notest "$TS"); CODE_SRC=$(notest "$CODE")
CONFIG=$(notest "$(by_ext '\.(ya?ml|json|toml|ini|conf|properties)$|(^|/)\.env\.(example|sample|template)$')")
YAML=$(by_ext '\.ya?ml$')

# grep -n over a file list (newline separated). Prints path:line:text.
gn() { local list="$1"; shift; [ -n "$list" ] || return 0; printf '%s\n' "$list" | tr '\n' '\0' | xargs -0 grep -HnE "$@" 2>/dev/null || true; }
cap() { awk -v n="$LIMIT" 'NR<=n{print} END{if(NR>n) printf "  ... %d more (use --full)\n", NR-n}'; }
trimline() { sed -E 's/[[:space:]]+/ /g' | cut -c1-160; }
header() { echo; echo "## $1"; }

section_areas() {
  header "areas (folder: files, main types)"
  printf '%s\n' "$FILES" | awk -F/ '
    { top=$1; if (NF>2 && (top=="internal"||top=="src"||top=="app"||top=="pkg"||top=="cmd"||top=="apps"||top=="services")) top=$1"/"$2
      if (NF==1) top="(root)"
      n=split($NF,a,"."); ext=(n>1)?a[n]:"-"
      c[top]++; e[top","ext]++; tops[top]=1 }
    END { for (t in tops) { best=""; list="";
            for (k in e) { split(k,p,","); if (p[1]==t) list=list" "p[2]":"e[k] }
            printf "%6d  %s %s\n", c[t], t, list } }' | sort -rn | cap
}

section_entry() {
  header "entry: Go HTTP routes"
  gn "$GO_SRC" '\.(GET|POST|PUT|PATCH|DELETE|Get|Post|Put|Patch|Delete|Handle|HandleFunc|Any|Group|Route)\("/[^"]*"' | trimline | cap
  header "entry: gRPC services"
  gn "$GO_SRC" 'Register[A-Za-z0-9]+Server\(' | trimline | cap
  header "entry: Go programs (main packages)"
  gn "$GO_SRC" '^func main\(\)' | cut -d: -f1 | cap
  header "entry: Next.js app router (pages and API routes)"
  printf '%s\n' "$TS_SRC" | grep -E '(^|/)app/(.*/)?(page|route)\.(tsx|ts|jsx|js)$' | while IFS= read -r f; do
    kind=page; case "$f" in */route.*) kind=api ;; esac
    path=$(printf '%s' "$f" | sed -E 's#^(.*/)?app/##; s#(^|/)(page|route)\.[a-z]+$##; s#\([^)]*\)/?##g; s#/$##')
    printf '%-5s /%s  (%s)\n' "$kind" "$path" "$f"
  done | sort | cap
  header "entry: Next.js pages router"
  printf '%s\n' "$TS_SRC" | grep -E '(^|/)pages/.*\.(tsx|ts|jsx|js)$' | grep -vE '/_(app|document|error)\.' | cap
  header "entry: server actions and middleware"
  { gn "$TS_SRC" "^[\"']use server[\"']" | cut -d: -f1; printf '%s\n' "$TS_SRC" | grep -E '(^|/)middleware\.(ts|js)$' || true; } | sort -u | cap
}

section_jobs() {
  header "jobs: scheduled work"
  { gn "$CODE_SRC" 'cron\.New\(|\.AddFunc\(|\.AddJob\(|gocron\.|time\.NewTicker\(|cron\.schedule\(|node-cron|@Scheduled|setInterval\('
    gn "$YAML" '^kind: CronJob' ; } | trimline | cap
}

section_messaging() {
  header "messaging: consumers"
  gn "$CODE_SRC" 'QueueSubscribe\(|\.Subscribe\(|ConsumeClaim\(|\.Consume\(|NewConsumer|kafka\.NewReader|\.ReadMessage\(|\.subscribe\(|\.consume\(|ReceiveMessage\(' | trimline | cap
  header "messaging: publishers"
  gn "$CODE_SRC" '\.Publish\(|\.Produce\(|WriteMessages\(|SendMessage\(|\.publish\(|PublishWithContext\(' | trimline | cap
}

section_outgoing() {
  header "outgoing: hosts named in code and config, not in tests or docs (count)"
  { gn "$CODE_SRC"$'\n'"$CONFIG" 'https?://[A-Za-z0-9.-]+' | grep -oE 'https?://[A-Za-z0-9.-]+' ; } | sed -E 's#https?://##' \
    | grep -vE '^(localhost|127\.0\.0\.1|0\.0\.0\.0|example\.(com|org)|www\.w3\.org|json-schema\.org|schemas\.|github\.com|raw\.githubusercontent\.com|www\.apache\.org|opensource\.org|tools\.ietf\.org|fonts\.(googleapis|gstatic)\.com)$' \
    | sort | uniq -c | sort -rn | cap
  header "outgoing: HTTP client calls per file (count)"
  gn "$CODE_SRC" 'http\.(Get|Post|Head|NewRequest(WithContext)?)\(|resty\.New|\.R\(\)\.(Get|Post|Put|Patch|Delete)|[^a-zA-Z]fetch\(|axios(\.[a-z]+)?\(' \
    | cut -d: -f1 | sort | uniq -c | sort -rn | cap
  header "outgoing: environment variables (count)"
  { gn "$GO_SRC" 'os\.(Getenv|LookupEnv)\("[A-Z0-9_]+"' | grep -oE '(Getenv|LookupEnv)\("[A-Z0-9_]+"' | grep -oE '[A-Z0-9_]+"' | tr -d '"'
    gn "$TS_SRC" 'process\.env\.[A-Z0-9_]+' | grep -oE 'process\.env\.[A-Z0-9_]+' | sed 's/process\.env\.//'
    printf '%s\n' "$FILES" | grep -E '(^|/)\.env\.(example|sample|template)$' | while IFS= read -r f; do grep -oE '^[A-Z0-9_]+=' "$f" | tr -d '='; done
  } | sort | uniq -c | sort -rn | cap
}

section_data() {
  header "data: migration folders (files)"
  printf '%s\n' "$FILES" | grep -iE '(^|/)(migrations?|migrate|db/migrate|schema)/' | sed -E 's#/[^/]+$##' | sort | uniq -c | sort -rn | cap
  header "data: tables created (from SQL)"
  gn "$(by_ext '\.sql$')" -i 'create table' | grep -oiE 'create table (if not exists )?[A-Za-z0-9_."]+' \
    | awk '{print $NF}' | tr -d '"' | sort -u | cap
}

section_contracts() {
  header "contracts: API and message definitions"
  printf '%s\n' "$FILES" | grep -iE '\.proto$|openapi[^/]*\.(ya?ml|json)$|swagger[^/]*\.(ya?ml|json)$|\.schema\.json$|\.graphql$|\.gql$|\.avsc$|asyncapi[^/]*\.ya?ml$' | cap
}

section_docs() {
  header "docs: existing documentation"
  printf '%s\n' "$FILES" | grep -iE '(^|/)readme[^/]*$|(^|/)(docs?|adr|adrs|wiki)/.*\.md$|\.adoc$' | grep -vE '^docs/(_templates|plans)/' | cap
}

section_tests() {
  header "tests: test files per folder"
  printf '%s\n' "$FILES" | grep -E '_test\.go$|\.(test|spec)\.(ts|tsx|js|jsx)$|(^|/)(tests?|__tests__|e2e)/' \
    | sed -E 's#/[^/]+$##' | sort | uniq -c | sort -rn | cap
  header "tests: test names (business rules often show here)"
  { gn "$GO" '^func (Test[A-Za-z0-9_]+)' | sed -E 's/^([^:]+):[0-9]+:func (Test[A-Za-z0-9_]+).*/\1: \2/'
    gn "$GO" '\{ *name: *"[^"]+"|\{"[^"]{8,}",' | grep -oE '^[^:]+|"[^"]{8,}"' | paste - - 2>/dev/null | sed 's/\t/: /'
    gn "$TS" "(it|test|describe)\\([\"'\`][^\"'\`]{6,}" | sed -E "s/^([^:]+):[0-9]+:.*(it|test|describe)\\([\"'\`]([^\"'\`]+).*/\\1: \\3/"
  } | trimline | cap
}

section_notes() {
  header "notes: comments that warn or explain (pitfall candidates)"
  gn "$CODE_SRC" '(//|#|/\*|\*) *(TODO|FIXME|HACK|XXX|NOTE|WARNING|IMPORTANT)\b|(//|#) *[Dd]o ?n[o'"'"']?t |(//|#) *[Nn]ever ' | trimline | cap
}

section_git() {
  git rev-parse --git-dir >/dev/null 2>&1 || { header "git"; echo "  (not a git repository)"; return; }
  header "git: remote branch prefixes (count)"
  git branch -r 2>/dev/null | sed 's#^ *[^/]*/##' | grep -v '^HEAD' | sed -E 's#^([^/]+)/.*#\1/*#' | sort | uniq -c | sort -rn | cap
  header "git: merges into each branch (last 500 merges)"
  git log --merges --format=%s -n 500 --all 2>/dev/null | sed -nE \
    -e "s/^Merge branch '([^']+)' into '([^']+)'.*/\1 -> \2/p" \
    -e "s/^Merge branch '([^']+)' of .* into ([^ ]+).*/\1 -> \2/p" \
    -e "s/^Merge pull request #[0-9]+ from [^/]+\/(.+)$/\1 -> (default branch)/p" \
    | sed -E 's#^([^/ ]+)/[^ ]* ->#\1/* ->#' | sort | uniq -c | sort -rn | cap
  header "git: cherry-picks (made with -x)"
  n=$(git log --all --grep='cherry picked from commit' --format=%h 2>/dev/null | wc -l | tr -d ' ')
  echo "  $n commits"; git log --all --grep='cherry picked from commit' --format='  %h %s' -n 5 2>/dev/null
  header "git: commit subject styles (last 300 commits, no merges)"
  git log --no-merges --format=%s -n 300 2>/dev/null | awk '
    /^[A-Z][A-Z0-9]+-[A-Za-z0-9]+[: ]/ {s["TASK-ID: ..."]++; next}
    /^(feat|fix|chore|docs|refactor|test|perf|build|ci|style|revert)(\([^)]*\))?!?: / {s["conventional (feat: / fix(scope): ...)"]++; next}
    /^\[[^]]+\] / {s["[tag] ..."]++; next}
    {s["other"]++}
    END {for (k in s) printf "%6d  %s\n", s[k], k}' | sort -rn
  echo "  examples:"; git log --no-merges --format='    %s' -n 8 2>/dev/null | cut -c1-100
  header "git: reverts and hotfixes (pitfall candidates)"
  git log --all --no-merges -i -E --grep='^revert|hotfix|rollback|incident' --format='  %h %ad %s' --date=short -n 25 2>/dev/null | cut -c1-140 | cap
  header "git: most changed files in the last 12 months"
  git log --since='12 months ago' --no-merges --name-only --format= -- "$ONLY_PATH" 2>/dev/null | grep -v '^$' \
    | grep -vE '(^|/)(node_modules|vendor)/|\.lock$|-lock\.json$|go\.sum$' | sort | uniq -c | sort -rn | head -15
}

echo "# Code map of $(basename "$root")${ONLY_PATH:+ (path: $ONLY_PATH)}"
echo "# $(printf '%s\n' "$FILES" | grep -c .) files. Every line is a lead to check, not a fact."
for s in "${sections[@]}"; do
  if declare -f "section_$s" >/dev/null; then "section_$s"; else echo "unknown section: $s" >&2; exit 1; fi
done
