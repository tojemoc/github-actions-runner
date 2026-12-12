#!/usr/bin/env bash
if pgrep -f 'Runner\.Worker' >/dev/null; then
  echo 'runner busy; skipping Watchtower update' >&2
  exit 75
fi
