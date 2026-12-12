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

pipeline_dir=
if [[ -n "${RUNNER_TEMP:-}" ]]; then
  runner_temp=$(realpath -m -- "${RUNNER_TEMP}")
  case "${runner_temp}" in
    "${work_root}"/*/_temp)
      pipeline_dir=${runner_temp%/*}
      ;;
    *)
      echo "unexpected runner temp path ${runner_temp}; skipping workspace cleanup" >&2
      exit 0
      ;;
  esac
else
  workspace_relative=${workspace#"${work_root}"/}
  case "${workspace_relative}" in
    */*/*)
      echo "cannot identify pipeline directory from nested workspace ${workspace}; skipping workspace cleanup" >&2
      exit 0
      ;;
    */*)
      pipeline_dir=${workspace%/*}
      ;;
    *)
      echo "unexpected workspace path ${workspace}; skipping workspace cleanup" >&2
      exit 0
      ;;
  esac
fi

case "${workspace}" in
  "${pipeline_dir}"/*) ;;
  *)
    echo "workspace ${workspace} is outside pipeline ${pipeline_dir}; skipping workspace cleanup" >&2
    exit 0
    ;;
esac

if [[ -d "${pipeline_dir}" ]]; then
  echo "Cleaning job workspace ${pipeline_dir}"
  shopt -s nullglob dotglob
  for entry in "${pipeline_dir}"/*; do
    case "${entry##*/}" in
      _actions|_temp|_tool) continue ;;
    esac
    sudo rm -rf --one-file-system -- "${entry}"
  done
fi
