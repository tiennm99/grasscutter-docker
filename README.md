# grasscutter-docker

Ready-to-run Docker images of [Grasscutter](https://github.com/Grasscutters/Grasscutter)
and its forks, with the game resources already inside. Each image packs one
all-in-one (AIO) build from [NotThorny's releases](https://github.com/NotThorny/Grasscutter/releases),
the same builds the [Cultivation](https://github.com/NotThorny/Cultivation)
launcher downloads, so a server needs nothing but MongoDB.

Images: `miti99/grasscutter:<tag>` on Docker Hub, for `linux/amd64` and
`linux/arm64`. Pick the tag by game version, such as `:7.0`, `:6.6` or
`:5.0`; `latest` is the newest build. Every tag is listed in
[docs/variants.md](docs/variants.md).

## Quick start

```sh
cd examples/bundled-mongodb
cp .env.example .env    # set GC_ACCESS_ADDRESS to this host's public IP
docker compose up -d
docker compose exec grasscutter gc-cmd account create <name>
```

Point Cultivation (or another proxy) at `https://<GC_ACCESS_ADDRESS>:443`
and play.

## Examples

| Example | Database |
| --- | --- |
| [bundled-mongodb](examples/bundled-mongodb/compose.yml) | MongoDB container next to the server |
| [external-mongodb](examples/external-mongodb/compose.yml) | Your own MongoDB, such as Atlas |
| [coolify-bundled-mongodb](examples/coolify-bundled-mongodb/compose.yml) | Coolify app with a MongoDB service |
| [coolify-external-mongodb](examples/coolify-external-mongodb/compose.yml) | Coolify app with your own MongoDB |

## Docs

- [Configuration](docs/configuration.md): environment variables, console, storage
- [Variants](docs/variants.md): image tags and how to build or add one
- [Deployment](docs/deployment.md): ports, firewalls, Coolify
- [Known issues](docs/known-issues.md)
