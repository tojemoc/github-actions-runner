#!/usr/bin/env bash
set -euo pipefail

cd /home/runner

if [[ ! -f .runner ]]; then
  : "${GH_PAT:?set GH_PAT to a token that can create runner registration tokens}"
  : "${ORG:?set ORG to the GitHub organization login}"

  if [[ -z "${RUNNER_NAME:-}" ]]; then
    : "${RUNNER_NAME_PREFIX:?set RUNNER_NAME or RUNNER_NAME_PREFIX}"
    container_name=$(curl -fsSL --unix-socket /var/run/docker.sock \
      "http://localhost/containers/$(hostname)/json" \
      | jq -r '.Name // empty')
    container_name=${container_name#/}
    if [[ ! "${container_name}" =~ -[0-9]+$ ]]; then
      echo "error: cannot derive runner replica index from container name ${container_name}" >&2
      exit 1
    fi
    RUNNER_NAME="${RUNNER_NAME_PREFIX}-${container_name##*-}"
  fi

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
