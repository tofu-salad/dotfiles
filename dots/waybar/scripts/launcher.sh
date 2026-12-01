#!/usr/bin/env bash
set -euo pipefail

args=(--anchor top-left --width 30)

if command -v uwsm-app >/dev/null 2>&1; then
	args+=(--launch-prefix='uwsm-app --')
fi

exec fuzzel "${args[@]}"
