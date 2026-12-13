#!/usr/bin/env bash
set -euo pipefail

pipeline_dir=/home/runner/_work/test-repo
workspace=${pipeline_dir}/test-repo
mkdir -p \
  "${workspace}/nested" \
  "${pipeline_dir}/secondary-checkout" \
  "${pipeline_dir}/_actions/actions/checkout/v6" \
  "${pipeline_dir}/_temp/job" \
  "${pipeline_dir}/_tool/node"
printf 'workspace data\n' > "${workspace}/nested/file"
printf 'secondary checkout data\n' > "${pipeline_dir}/secondary-checkout/file"
printf 'action cache\n' > "${pipeline_dir}/_actions/actions/checkout/v6/action.yml"
printf 'runner temp\n' > "${pipeline_dir}/_temp/job/file"
printf 'tool cache\n' > "${pipeline_dir}/_tool/node/file"
sudo mkdir -p "${workspace}/root-owned"
sudo chown root:root "${workspace}/root-owned"
sudo chmod 0700 "${workspace}/root-owned"

eas_tmp=/tmp/runner/eas-build-local-nodejs/build
yarn_tmp=/tmp/xfs-cleanup-test
symlink_target=/home/runner/eas-symlink-target
mkdir -p "${eas_tmp}" "${yarn_tmp}" "${symlink_target}/eas-build-local-nodejs"
printf 'eas build data\n' > "${eas_tmp}/file"
printf 'yarn temp data\n' > "${yarn_tmp}/file"
printf 'symlink target data\n' > "${symlink_target}/eas-build-local-nodejs/file"
ln -s "${symlink_target}" /tmp/eas-parent-symlink
cat > /tmp/stubborn-daemon.sh <<'EOF'
trap '' TERM
while :; do
  sleep 1
done
EOF
bash -c 'exec -a org.gradle.launcher.daemon.bootstrap.GradleDaemon sleep 300' &
bash -c 'exec -a org.jetbrains.kotlin.daemon.KotlinCompileDaemon sleep 300' &
bash -c 'exec -a org.gradle.process.internal.worker.GradleWorkerMain bash /tmp/stubborn-daemon.sh' &
sleep 0.2
if ! pgrep -f 'org\.gradle\.process\.internal\.worker\.GradleWorkerMain' >/dev/null; then
  echo 'stubborn Gradle worker test process did not start' >&2
  exit 1
fi

(cd "${workspace}" && RUNNER_WORKSPACE="${pipeline_dir}" GITHUB_WORKSPACE="${workspace}" /usr/local/bin/cleanup-job.sh)

if [[ -e /tmp/runner/eas-build-local-nodejs || -e "${yarn_tmp}" ]]; then
  echo 'temporary Android or Yarn build state was not removed' >&2
  exit 1
fi
if [[ ! -f "${symlink_target}/eas-build-local-nodejs/file" ]]; then
  echo 'cleanup followed a symlinked temporary parent directory' >&2
  exit 1
fi
if pgrep -f 'org\.gradle\.launcher\.daemon\.bootstrap\.GradleDaemon' >/dev/null || \
  pgrep -f 'org\.gradle\.process\.internal\.worker\.GradleWorkerMain' >/dev/null || \
  pgrep -f 'org\.jetbrains\.kotlin\.daemon\.KotlinCompileDaemon' >/dev/null; then
  echo 'Gradle or Kotlin build daemons were not stopped' >&2
  exit 1
fi

if [[ -e "${workspace}" || -e "${pipeline_dir}/secondary-checkout" ]]; then
  echo 'job checkout directories were not removed' >&2
  exit 1
fi
for kept in \
  "${pipeline_dir}/_actions/actions/checkout/v6/action.yml" \
  "${pipeline_dir}/_temp/job/file" \
  "${pipeline_dir}/_tool/node/file"; do
  if [[ ! -f "${kept}" ]]; then
    echo "runner-internal cache or bookkeeping was removed: ${kept}" >&2
    exit 1
  fi
done

nested_pipeline=/home/runner/_work/nested-repo
nested_workspace=${nested_pipeline}/nested/checkout
mkdir -p "${nested_workspace}" "${nested_pipeline}/_temp"
printf 'nested checkout data\n' > "${nested_workspace}/file"
RUNNER_WORKSPACE="${nested_pipeline}" GITHUB_WORKSPACE="${nested_workspace}" /usr/local/bin/cleanup-job.sh
if [[ -e "${nested_pipeline}/nested" || ! -d "${nested_pipeline}/_temp" ]]; then
  echo 'nested workspace cleanup removed the wrong pipeline content' >&2
  exit 1
fi

canary=/tmp/cleanup-job-canary
mkdir -p "${canary}/project"
RUNNER_WORKSPACE="${pipeline_dir}" GITHUB_WORKSPACE="${canary}/project" /usr/local/bin/cleanup-job.sh 2>/dev/null
if [[ ! -d "${canary}/project" ]]; then
  echo 'cleanup hook removed a directory outside the runner work root' >&2
  exit 1
fi

mkdir -p /home/runner/_work/guard
RUNNER_WORKSPACE=/home/runner/_work GITHUB_WORKSPACE=/home/runner/_work /usr/local/bin/cleanup-job.sh 2>/dev/null
if [[ ! -d /home/runner/_work/guard ]]; then
  echo 'cleanup hook removed the whole runner work root' >&2
  exit 1
fi
