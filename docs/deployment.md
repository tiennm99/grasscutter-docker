# Deployment

## Ports

| Port | Protocol | Use |
| --- | --- | --- |
| 443 | TCP | HTTP dispatch: login and region list. Any HTTP reverse proxy can front it. |
| 22102 | UDP | Game traffic (KCP). Must reach the container directly. |

Open UDP 22102 in every firewall in front of the host, including a cloud
provider's security list. No HTTP proxy carries it: not Traefik, not a
Cloudflare-proxied record.

## Connect a client

Use [Cultivation](https://github.com/NotThorny/Cultivation) or another proxy
that redirects the game's dispatch requests. Set the server address to the
dispatch host and port, with HTTPS on when dispatch uses TLS (directly or
through a proxy). The game then connects to `server.game.accessAddress` on
UDP 22102, as dispatch reports it.

## Coolify

Two Docker Compose apps, one per database:

- [`examples/coolify-bundled-mongodb`](../examples/coolify-bundled-mongodb/compose.yml)
  runs MongoDB as a second service with its own volume.
- [`examples/coolify-external-mongodb`](../examples/coolify-external-mongodb/compose.yml)
  connects to your own MongoDB, such as Atlas, through `GC_DB_URI`. For
  Atlas, allow the server's public IP in Network Access.

To deploy one:

1. Create a Docker Compose resource from this repository (or paste the file)
   with the example's folder as base directory, such as
   `/examples/coolify-bundled-mongodb`.
2. Give the `grasscutter` service a domain. Coolify routes it to container
   port 443 and terminates TLS, so dispatch runs plain HTTP inside
   (`GC_DISPATCH_TLS=false`) and advertises port 443.
3. Set `GC_GAME_ACCESS_ADDRESS` to the server's public IP. When the domain is
   proxied by Cloudflare, it cannot carry the game's UDP traffic. For the
   external example, also set `GC_DB_URI`.
4. Open UDP 22102 in the server's firewall.
5. Deploy, then create an account from the service's terminal:
   `gc-cmd account create <name>`.

## Resources

Plan for about 3 GB of disk per pulled tag and 2 to 4 GB of RAM for the
server. Set `JAVA_OPTS=-Xmx<size>` to cap the heap.
