#!/usr/bin/env bash
set -euo pipefail

cd /home/runner
mkdir -p /tmp/test-bin

cat > /tmp/test-bin/curl <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$@" > /tmp/curl-args
if [[ " $* " == *' --unix-socket '* ]]; then
  printf '{"Name":"/root-runner-tojemoc-3"}'
else
  printf '{"token":"fresh-token"}'
fi
EOF

cat > config.sh <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$@" > /tmp/config-args
: > .runner
EOF

cat > run.sh <<'EOF'
#!/usr/bin/env bash
printf 'run-started\n'
printf 'GH_PAT=%s\n' "${GH_PAT-unset}"
if [[ -f /tmp/curl-args ]]; then cat /tmp/curl-args; fi
if [[ -f /tmp/config-args ]]; then cat /tmp/config-args; fi
EOF

chmod +x /tmp/test-bin/curl config.sh run.sh

assert_output_line() {
  if ! grep -Fxq -- "$1" <<<"${output}"; then
    echo "missing output line: $1" >&2
    echo "${output}" >&2
    exit 1
  fi
}

output=$(
  PATH="/tmp/test-bin:$PATH" \
  GH_PAT=secret \
  ORG=tojemoc \
  RUNNER_NAME=test-runner \
  RUNNER_LABELS=test-label,cached \
  RUNNER_GROUP=sofie \
  /usr/local/bin/start-runner
)

assert_output_line 'run-started'
assert_output_line 'GH_PAT=unset'
assert_output_line 'Authorization: Bearer secret'
assert_output_line 'https://api.github.com/orgs/tojemoc/actions/runners/registration-token'
assert_output_line '--replace'
assert_output_line 'https://github.com/tojemoc'
assert_output_line 'fresh-token'
assert_output_line 'test-runner'
assert_output_line 'test-label,cached'
assert_output_line '--runnergroup'
assert_output_line 'sofie'

rm -f .runner /tmp/curl-args /tmp/config-args
output=$(
  PATH="/tmp/test-bin:$PATH" \
  GH_PAT=secret \
  ORG=tojemoc \
  RUNNER_NAME=test-runner \
  RUNNER_LABELS=test-label,cached \
  /usr/local/bin/start-runner
)
if grep -Fxq -- '--runnergroup' <<<"${output}"; then
  echo 'runner group flag was passed when RUNNER_GROUP was unset' >&2
  exit 1
fi

rm -f .runner /tmp/curl-args /tmp/config-args
output=$(
  PATH="/tmp/test-bin:$PATH" \
  GH_PAT=secret \
  ORG=tojemoc \
  RUNNER_NAME_PREFIX=tojemoc-runner \
  /usr/local/bin/start-runner
)
assert_output_line 'tojemoc-runner-3'

rm /tmp/curl-args /tmp/config-args
output=$(/usr/local/bin/start-runner)

assert_output_line 'run-started'
assert_output_line 'GH_PAT=unset'
if [[ -e /tmp/curl-args || -e /tmp/config-args ]]; then
  echo 'configured runner must not register again' >&2
  exit 1
fi

/usr/local/bin/watchtower-pre-update

cp "$(command -v sleep)" /tmp/Runner.Worker
chmod +x /tmp/Runner.Worker
/tmp/Runner.Worker 60 &
worker_pid=$!
worker_ready=false
for _ in {1..20}; do
  if ps -p "${worker_pid}" -o args= | grep -Fq '/tmp/Runner.Worker'; then
    worker_ready=true
    break
  fi
  sleep 0.1
done
if [[ "${worker_ready}" != true ]]; then
  kill "${worker_pid}" 2>/dev/null || true
  echo 'fake worker did not start' >&2
  exit 1
fi
if /usr/local/bin/watchtower-pre-update >/tmp/watchtower-output 2>&1; then
  kill "${worker_pid}"
  echo 'busy runner was not detected' >&2
  exit 1
else
  watchtower_status=$?
fi
kill "${worker_pid}"
wait "${worker_pid}" 2>/dev/null || true

if [[ "${watchtower_status}" -ne 75 ]]; then
  echo "busy runner hook exited ${watchtower_status}, expected 75" >&2
  exit 1
fi
grep -Fq 'runner busy' /tmp/watchtower-output
/usr/local/bin/watchtower-pre-update
