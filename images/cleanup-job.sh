#!/usr/bin/env bash
set -euo pipefail

work_root=/home/runner/_work
workspace_input=${GITHUB_WORKSPACE:-}

if [[ -z "${workspace_input}" ]]; then
  echo 'GITHUB_WORKSPACE is not set; skipping workspace cleanup' >&2
  exit 0
fi

workspace=$(realpath -m -- "${workspace_input}")

case "${workspace}" in
  "${work_root}"/*/*) ;;
  *)
    echo "unexpected workspace path ${workspace}; skipping workspace cleanup" >&2
    exit 0
    ;;
esac

pipeline_dir=${workspace%/*}

case "${pipeline_dir}" in
  "${work_root}"/*) ;;
  *)
    echo "unexpected pipeline path ${pipeline_dir}; skipping workspace cleanup" >&2
    exit 0
    ;;
esac

if [[ -d "${pipeline_dir}" ]]; then
  echo "Cleaning job workspace ${pipeline_dir}"
  sudo rm -rf --one-file-system -- "${pipeline_dir}"
fi
