#!/usr/bin/env bash
# Decides if the job deploys the commit $SHA to the environment $ENVIRONMENT.
# Writes deploy=true or deploy=false to $GITHUB_OUTPUT.
set -euo pipefail

skip() {
  echo "::notice::$1 The job deploys nothing."
  echo "deploy=false" >>"$GITHUB_OUTPUT"
  exit 0
}

missing=()
for name in DEPLOY_ROLE_ARN AWS_REGION SITE_SSM_PREFIX; do
  if [ -z "${!name:-}" ]; then
    missing+=("$name")
  fi
done

if [ "${#missing[@]}" -eq 3 ]; then
  if [ "${ALLOW_STUB:-false}" != true ]; then
    echo "::error::The environment $ENVIRONMENT has no target. Set the variables DEPLOY_ROLE_ARN, AWS_REGION and SITE_SSM_PREFIX in the environment."
    exit 1
  fi
  skip "The environment $ENVIRONMENT has no target. The variables DEPLOY_ROLE_ARN, AWS_REGION and SITE_SSM_PREFIX are empty."
fi
if [ "${#missing[@]}" -gt 0 ]; then
  echo "::error::The environment $ENVIRONMENT is partly configured. These variables are empty: ${missing[*]}. Set DEPLOY_ROLE_ARN, AWS_REGION and SITE_SSM_PREFIX in the environment, or set none of them."
  exit 1
fi

# A run that is not for the newest commit of main must not replace a newer build.
if [ "$GITHUB_EVENT_NAME" = push ]; then
  head=$(gh api "repos/$GITHUB_REPOSITORY/commits/main" --jq .sha)
  if [ "$head" != "$SHA" ]; then
    skip "The branch main is at $head. This run is for the older commit $SHA."
  fi
fi

echo "deploy=true" >>"$GITHUB_OUTPUT"
