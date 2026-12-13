#!/usr/bin/env bash
set -euo pipefail

work_root=/home/runner/_work
workspace_input=${GITHUB_WORKSPACE:-}
daemon_pattern='org\.gradle\.launcher\.daemon\.bootstrap\.GradleDaemon|org\.gradle\.process\.internal\.worker\.GradleWorkerMain|org\.jetbrains\.kotlin\.daemon\.KotlinCompileDaemon'

daemon_pids=$(pgrep -f "${daemon_pattern}" || true)
if [[ -n "${daemon_pids}" ]]; then
  sudo kill ${daemon_pids} 2>/dev/null || true
fi
sudo rm -rf --one-file-system -- /tmp/*/eas-build-local-nodejs /tmp/xfs-*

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

pipeline_input=${RUNNER_WORKSPACE:-}
if [[ -z "${pipeline_input}" ]]; then
  echo 'RUNNER_WORKSPACE is not set; skipping workspace cleanup' >&2
  exit 0
fi

pipeline_dir=$(realpath -m -- "${pipeline_input}")
case "${pipeline_dir}" in
  "${work_root}"/*) ;;
  *)
    echo "unexpected pipeline path ${pipeline_dir}; skipping workspace cleanup" >&2
    exit 0
    ;;
esac

case "${workspace}" in
  "${pipeline_dir}"/*) ;;
  *)
    echo "workspace ${workspace} is outside pipeline ${pipeline_dir}; skipping workspace cleanup" >&2
    exit 0
    ;;
esac

if [[ -d "${pipeline_dir}" ]]; then
  # The runner starts hook scripts in the checkout; move out before deleting it.
  cd "${work_root}"
  echo "Cleaning job workspace ${pipeline_dir}"
  shopt -s nullglob dotglob
  for entry in "${pipeline_dir}"/*; do
    case "${entry##*/}" in
      _actions|_temp|_tool) continue ;;
    esac
    sudo rm -rf --one-file-system -- "${entry}"
  done
fi
