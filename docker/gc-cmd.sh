#!/bin/sh
# Run one server console command: docker exec <container> gc-cmd <command...>
set -eu
console=/tmp/grasscutter-console
if [ ! -p "$console" ]; then
	echo "gc-cmd: no console FIFO; the container runs with a terminal, use docker attach" >&2
	exit 1
fi
printf '%s\n' "$*" >"$console"
