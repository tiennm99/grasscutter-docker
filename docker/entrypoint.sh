#!/bin/sh
# Apply GC_* environment variables to config.json, then start the server.
# The single-quoted $v below are jq variables, not shell ones.
# shellcheck disable=SC2016
set -eu

cd /app
cfg=config.json
[ -s "$cfg" ] || echo '{}' >"$cfg"

# Rewrite in place with cat, so a bind-mounted config.json keeps its inode.
patch_config() {
	tmp=$(mktemp)
	jq "$@" "$cfg" >"$tmp"
	cat "$tmp" >"$cfg"
	rm -f "$tmp"
}

if [ -n "${GC_DB_URI:-}" ]; then
	patch_config --arg v "$GC_DB_URI" \
		'.databaseInfo.server.connectionUri = $v | .databaseInfo.game.connectionUri = $v'
fi
if [ -n "${GC_DB_NAME:-}" ]; then
	patch_config --arg v "$GC_DB_NAME" \
		'.databaseInfo.server.collection = $v | .databaseInfo.game.collection = $v'
fi
if [ -n "${GC_ACCESS_ADDRESS:-}" ]; then
	patch_config --arg v "$GC_ACCESS_ADDRESS" \
		'.server.http.accessAddress = $v | .server.game.accessAddress = $v'
fi
if [ -n "${GC_GAME_ACCESS_ADDRESS:-}" ]; then
	patch_config --arg v "$GC_GAME_ACCESS_ADDRESS" '.server.game.accessAddress = $v'
fi
if [ -n "${GC_DISPATCH_ACCESS_PORT:-}" ]; then
	patch_config --argjson v "$GC_DISPATCH_ACCESS_PORT" '.server.http.accessPort = $v'
fi
if [ -n "${GC_GAME_ACCESS_PORT:-}" ]; then
	patch_config --argjson v "$GC_GAME_ACCESS_PORT" '.server.game.accessPort = $v'
fi
if [ -n "${GC_DISPATCH_TLS:-}" ]; then
	patch_config --argjson v "$GC_DISPATCH_TLS" '.server.http.encryption.useEncryption = $v'
fi
if [ -n "${GC_CONFIG_JSON:-}" ]; then
	patch_config --argjson v "$GC_CONFIG_JSON" '. * $v'
fi

# The server console reads stdin and spins on EOF when stdin is closed. Without
# a terminal, read from a FIFO held open here instead; gc-cmd writes to it.
if [ ! -t 0 ]; then
	console=/tmp/grasscutter-console
	rm -f "$console"
	mkfifo "$console"
	exec 0<>"$console"
fi

# JAVA_OPTS is a space-separated option list, so it is split on purpose.
# shellcheck disable=SC2086
exec java ${JAVA_OPTS:-} -jar grasscutter.jar "$@"
