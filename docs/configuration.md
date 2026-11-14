# Configuration

The image ships the AIO build's own `config.json`, with two changes made at
build time: `folderStructure.resources` is `./resources/` (the unpacked
resources), and the bind ports are `443/tcp` (HTTP dispatch) and `22102/udp`
(game) in every tag.

At each start, `entrypoint.sh` writes these variables into `/app/config.json`.
Unset variables leave the file as it is.

| Variable | Sets | Example |
| --- | --- | --- |
| `GC_DB_URI` | `databaseInfo.server.connectionUri` and `databaseInfo.game.connectionUri` | `mongodb://mongodb:27017` |
| `GC_DB_NAME` | `databaseInfo.server.collection` and `databaseInfo.game.collection` (the database name) | `grasscutter` |
| `GC_ACCESS_ADDRESS` | `server.http.accessAddress` and `server.game.accessAddress` | `203.0.113.10` |
| `GC_GAME_ACCESS_ADDRESS` | `server.game.accessAddress` only, applied after `GC_ACCESS_ADDRESS` | `203.0.113.10` |
| `GC_DISPATCH_ACCESS_PORT` | `server.http.accessPort`, the port clients use when it differs from the bind port | `443` |
| `GC_GAME_ACCESS_PORT` | `server.game.accessPort` | `22102` |
| `GC_DISPATCH_TLS` | `server.http.encryption.useEncryption` (`true` or `false`) | `false` |
| `GC_CONFIG_JSON` | Any other setting: a JSON object deep-merged into the config last | `{"account":{"autoCreate":false}}` |
| `JAVA_OPTS` | Extra JVM options, space-separated | `-Xmx4g` |

The access address is what the server tells game clients to connect to, so it
must be reachable from them: a public IP, or a hostname that resolves to the
host directly. A Cloudflare-proxied hostname works for dispatch but not for the
game's UDP traffic; use `GC_GAME_ACCESS_ADDRESS` to give the game a direct
address.

Whether dispatch uses TLS by default depends on the AIO build (the LunaGC
builds ship it off). Check with:

```sh
docker run --rm --entrypoint jq miti99/grasscutter:<tag> .server.http.encryption /app/config.json
```

The `keystore.p12` the AIO build ships is Grasscutter's publicly shared
self-signed keystore. For a public server, put a TLS-terminating proxy in
front and set `GC_DISPATCH_TLS=false`, or mount your own keystore over
`/app/keystore.p12`.

## Full config file

To manage the whole file yourself, bind-mount it:

```yaml
volumes:
  - ./config.json:/app/config.json
```

Start from the image's copy:
`docker run --rm --entrypoint cat miti99/grasscutter:<tag> /app/config.json > config.json`.
The `GC_*` variables still apply on top of a mounted file and rewrite it in
place. Make the file writable by uid `10001`, the user the server runs as.

## Console

Without a terminal, the server console reads from a FIFO. Send one command
with `gc-cmd`; its output appears in the container log:

```sh
docker exec <container> gc-cmd account create <name>
docker logs -f <container>
```

When the container runs with `tty: true` and `stdin_open: true`, the console
reads the terminal instead: use `docker attach <container>` and detach with
Ctrl-P Ctrl-Q.

## Storage

Accounts and player data live in MongoDB, so the server container keeps no
state worth a volume. Logs go to stdout and to `/app/logs`; mount a volume
there to keep the files across container recreation. Mount a folder over
`/app/plugins` only when you add plugins of your own; the mount hides the
plugins the AIO build ships.
