#!/usr/bin/env bash
# Finds the run that holds the build of the commit $SHA for the environment $ENVIRONMENT.
# Writes run-id to $GITHUB_OUTPUT.
set -euo pipefail

# GitHub gives these names to the jobs that deploy.yml runs for dev.
DEV_JOBS=("Deploy to dev / Deploy" "Deploy to dev / Smoke test")

dev_passed() {
  local passed name
  passed=$(gh api "repos/$GITHUB_REPOSITORY/actions/runs/$1/jobs?filter=latest&per_page=100" --jq '.jobs[] | select(.conclusion == "success") | .name')
  for name in "${DEV_JOBS[@]}"; do
    grep --fixed-strings --line-regexp --quiet "$name" <<<"$passed" || return 1
  done
}

if [[ ! "$SHA" =~ ^[0-9a-f]{40}$ ]]; then
  echo "::error::'$SHA' is not a full commit SHA."
  exit 1
fi
workflow="${GITHUB_WORKFLOW_REF%@*}"
workflow="${workflow##*/}"
artifact="frontend-$SHA"

runs=$(gh api "repos/$GITHUB_REPOSITORY/actions/workflows/$workflow/runs?head_sha=$SHA&branch=main&event=push&per_page=100" --jq '.workflow_runs[].id')
refused=""
for run in $runs; do
  found=$(gh api "repos/$GITHUB_REPOSITORY/actions/runs/$run/artifacts?name=$artifact" --jq '[.artifacts[] | select(.expired | not)] | length')
  if [ "$found" -eq 0 ]; then
    continue
  fi
  # In the run that built the commit, the prod job starts only after the dev jobs.
  if [ "$ENVIRONMENT" = prod ] && [ "$run" != "$GITHUB_RUN_ID" ] && ! dev_passed "$run"; then
    refused="$run"
    continue
  fi
  echo "The build is in run $run."
  echo "run-id=$run" >>"$GITHUB_OUTPUT"
  exit 0
done

if [ -n "$refused" ]; then
  echo "::error::Run $refused has the artifact $artifact, but its deployment to dev or its smoke test did not succeed. Prod gets only a build that passed on dev."
else
  echo "::error::No run of $workflow for a push to main has the artifact $artifact. The commit was not built from main, or the artifact is expired."
fi
exit 1
