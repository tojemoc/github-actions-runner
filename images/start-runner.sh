#!/usr/bin/env bash
set -euo pipefail

cd /home/runner

if [[ ! -f .runner ]]; then
  : "${GH_PAT:?set GH_PAT to a token that can create runner registration tokens}"
  : "${ORG:?set ORG to the GitHub organization login}"
  : "${RUNNER_NAME:?set RUNNER_NAME to a stable unique runner name}"

  registration_token=$(curl -fsSL -X POST \
    -H "Authorization: Bearer ${GH_PAT}" \
    -H "Accept: application/vnd.github+json" \
    "https://api.github.com/orgs/${ORG}/actions/runners/registration-token" \
    | jq -r '.token // empty')

  if [[ -z "${registration_token}" ]]; then
    echo "error: GitHub did not return a runner registration token" >&2
    exit 1
  fi

  config_args=(
    --unattended --replace
    --url "https://github.com/${ORG}"
    --token "${registration_token}"
    --name "${RUNNER_NAME}"
    --labels "${RUNNER_LABELS:-self-hosted,linux,cached}"
  )
  if [[ -n "${RUNNER_GROUP:-}" ]]; then
    config_args+=(--runnergroup "${RUNNER_GROUP}")
  fi
  ./config.sh "${config_args[@]}"
fi

unset GH_PAT
exec ./run.sh
