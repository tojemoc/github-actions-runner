#!/usr/bin/env bash
set -euo pipefail

cd /home/runner
mkdir -p /tmp/test-bin

cat > /tmp/test-bin/curl <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$@" > /tmp/curl-args
printf '{"token":"fresh-token"}'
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

rm /tmp/curl-args /tmp/config-args
output=$(/usr/local/bin/start-runner)

assert_output_line 'run-started'
assert_output_line 'GH_PAT=unset'
if [[ -e /tmp/curl-args || -e /tmp/config-args ]]; then
  echo 'configured runner must not register again' >&2
  exit 1
fi
