#!/usr/bin/env bash
set -euo pipefail

pipeline_dir=/home/runner/_work/test-repo
workspace=${pipeline_dir}/test-repo
mkdir -p "${workspace}/nested"
printf 'workspace data\n' > "${workspace}/nested/file"
sudo mkdir -p "${workspace}/root-owned"
sudo chown root:root "${workspace}/root-owned"
sudo chmod 0700 "${workspace}/root-owned"

GITHUB_WORKSPACE="${workspace}" /usr/local/bin/cleanup-job

if [[ -e "${pipeline_dir}" ]]; then
  echo 'pipeline directory was not removed' >&2
  exit 1
fi

canary=/tmp/cleanup-job-canary
mkdir -p "${canary}/project"
GITHUB_WORKSPACE="${canary}/project" /usr/local/bin/cleanup-job 2>/dev/null
if [[ ! -d "${canary}/project" ]]; then
  echo 'cleanup hook removed a directory outside the runner work root' >&2
  exit 1
fi

mkdir -p /home/runner/_work/guard
GITHUB_WORKSPACE=/home/runner/_work /usr/local/bin/cleanup-job 2>/dev/null
if [[ ! -d /home/runner/_work/guard ]]; then
  echo 'cleanup hook removed the whole runner work root' >&2
  exit 1
fi
