#!/usr/bin/env bash
# Tests find-build.sh and select-target.sh with a stub in place of gh.
set -uo pipefail

here="$(cd "$(dirname "$0")" && pwd)"
scripts="$(dirname "$here")"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

export PATH="$here/stub:$PATH"
export GH_FIXTURE="$tmp/fixture.json"
export GITHUB_OUTPUT="$tmp/output"
export GITHUB_REPOSITORY=owner/repo
export GITHUB_WORKFLOW_REF=owner/repo/.github/workflows/deploy.yml@refs/heads/main

A=aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa
B=bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb
failures=0

# run_json <id> <branch> <event> <status> <conclusion> <artifact: yes|expired|no> <dev deploy> <dev smoke> <prod deploy>
run_json() {
  local artifacts="[]"
  case "$6" in
    yes) artifacts="[{\"name\": \"frontend-$A\", \"expired\": false}]" ;;
    expired) artifacts="[{\"name\": \"frontend-$A\", \"expired\": true}]" ;;
  esac
  jq --null-input --argjson id "$1" --arg sha "$A" --arg branch "$2" --arg event "$3" --arg status "$4" --arg conclusion "$5" \
    --argjson artifacts "$artifacts" --arg dev "$7" --arg smoke "$8" --arg prod "$9" \
    '{id: $id, head_sha: $sha, head_branch: $branch, event: $event, status: $status, conclusion: $conclusion, artifacts: $artifacts,
      jobs: [
        {name: "Build", conclusion: "success"},
        {name: "Deploy to dev / Deploy", conclusion: $dev},
        {name: "Deploy to dev / Smoke test", conclusion: $smoke},
        {name: "Deploy to prod / Deploy", conclusion: $prod}
      ]}'
}

# fixture <run JSON>...: the head of main is B.
fixture() {
  printf '%s\n' "$@" | jq --slurp --arg main "$B" '{main: $main, runs: .}' >"$GH_FIXTURE"
}

# check <name> <expected exit code> <expected text in the output or in $GITHUB_OUTPUT> <command>...
check() {
  local name="$1" want_code="$2" want_text="$3" out code
  shift 3
  : >"$GITHUB_OUTPUT"
  out=$("$@" 2>&1)
  code=$?
  if [ "$code" -eq "$want_code" ] && grep --fixed-strings --quiet -- "$want_text" <<<"$out"$'\n'"$(cat "$GITHUB_OUTPUT")"; then
    echo "ok   $name"
  else
    echo "FAIL $name: exit code $code, expected $want_code with the text '$want_text'"
    printf '       %s\n' "$out"
    failures=$((failures + 1))
  fi
}

find_build() {
  env GITHUB_RUN_ID="$1" SHA="$2" ENVIRONMENT="$3" "$scripts/find-build.sh"
}

select_target() {
  env ENVIRONMENT="$1" ALLOW_STUB="$2" GITHUB_EVENT_NAME="$3" SHA="$4" \
    DEPLOY_ROLE_ARN="$5" AWS_REGION="$6" SITE_SSM_PREFIX="$7" "$scripts/select-target.sh"
}

manual="$(run_json 900 main workflow_dispatch in_progress "" no "" "" "")"

fixture "$manual" "$(run_json 100 main push waiting "" yes success success waiting)"
check "find: run waits for the prod approval, dev" 0 "run-id=100" find_build 900 "$A" dev
check "find: run waits for the prod approval, prod" 0 "run-id=100" find_build 900 "$A" prod

fixture "$manual" "$(run_json 100 main push completed failure yes success success failure)"
check "find: prod approval rejected, dev" 0 "run-id=100" find_build 900 "$A" dev
check "find: prod approval rejected, prod" 0 "run-id=100" find_build 900 "$A" prod

fixture "$manual" "$(run_json 100 main push completed failure yes failure skipped skipped)"
check "find: dev deployment failed, dev" 0 "run-id=100" find_build 900 "$A" dev
check "find: dev deployment failed, prod refuses" 1 "did not succeed" find_build 900 "$A" prod

fixture "$manual" "$(run_json 100 main push completed failure yes success failure skipped)"
check "find: dev smoke test failed, prod refuses" 1 "did not succeed" find_build 900 "$A" prod

fixture "$manual" "$(run_json 100 main push completed success yes success skipped success)"
check "find: dev deployment skipped, prod refuses" 1 "did not succeed" find_build 900 "$A" prod

fixture "$(run_json 100 main push in_progress "" yes success skipped "")"
check "find: prod job of the run that built the commit" 0 "run-id=100" find_build 100 "$A" prod

fixture "$manual" "$(run_json 100 main push completed failure no "" "" "")"
check "find: no artifact" 1 "No run of deploy.yml for a push to main has the artifact" find_build 900 "$A" dev

fixture "$manual" "$(run_json 100 main push completed success expired success success success)"
check "find: expired artifact" 1 "No run of deploy.yml for a push to main has the artifact" find_build 900 "$A" dev

fixture "$manual" "$(run_json 100 feature push completed success yes success success success)"
check "find: run from another branch" 1 "No run of deploy.yml for a push to main has the artifact" find_build 900 "$A" dev

fixture "$manual" "$(run_json 100 main pull_request completed success yes success success success)"
check "find: run from another event" 1 "No run of deploy.yml for a push to main has the artifact" find_build 900 "$A" dev

fixture "$manual" "$(run_json 200 main push completed failure no "" "" "")" "$(run_json 100 main push waiting "" yes success success waiting)"
check "find: second run for the commit has the artifact" 0 "run-id=100" find_build 900 "$A" dev

check "find: short SHA" 1 "is not a full commit SHA" find_build 900 aaaaaaa dev

fixture
check "target: all variables, head of main" 0 "deploy=true" select_target dev false push "$B" arn us-east-1 /prefix
check "target: all variables, older commit of a push run" 0 "deploy=false" select_target dev false push "$A" arn us-east-1 /prefix
check "target: older commit gives a notice" 0 "This run is for the older commit" select_target dev false push "$A" arn us-east-1 /prefix
check "target: all variables, older commit of a manual start" 0 "deploy=true" select_target dev false workflow_dispatch "$A" arn us-east-1 /prefix
check "target: no variables, stub permitted" 0 "deploy=false" select_target prod true push "$B" "" "" ""
check "target: no variables, stub not permitted" 1 "has no target" select_target dev false push "$B" "" "" ""
check "target: only the role" 1 "These variables are empty: AWS_REGION SITE_SSM_PREFIX" select_target prod true push "$B" arn "" ""
check "target: no prefix" 1 "These variables are empty: SITE_SSM_PREFIX" select_target dev false push "$B" arn us-east-1 ""
check "target: no role" 1 "These variables are empty: DEPLOY_ROLE_ARN" select_target dev false push "$B" "" us-east-1 /prefix

if [ "$failures" -gt 0 ]; then
  echo "$failures test(s) failed."
  exit 1
fi
echo "All tests passed."
