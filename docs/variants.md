# Variants

Each image tag packs one AIO archive from NotThorny's `culti-aio` or
`archive` release. [`variants.json`](../variants.json) maps every tag to its
archive and sha256; the build fails if the download does not match.

| Family | Tags | Server |
| --- | --- | --- |
| LunaGC | `lunagc-5.0`, `5.3`, `5.4`, `6.0`, `6.1`, `6.5`, `6.6`, `7.0` | LunaGC fork for game versions 5.0 to 7.0 |
| UnknownAnimeGamePS | `unknownanimegameps-5.2` | UnknownAnimeGamePS fork, game 5.2 |
| Grasscutter (Cultivation AIO) | `grasscutter-culti-3.5`, `3.6`, `3.7`, `4.0` | Grasscutter builds NotThorny packed for Cultivation |
| Grasscutter Quests | `grasscutter-quests-4.0` | Grasscutter 4.0 with quest fixes |
| Grasscutter | `grasscutter-2.6`, `2.7`, `2.8`, `2.8-dev`, `3.0`, `3.1`, `3.2`, `3.3`, `3.4`, `3.7`, `4.7` | Older AIO builds, per game version |

`latest` points at the tag named by `latest` in `variants.json`, currently
`lunagc-7.0`. The number in a tag is the game version the server targets; the
client must match it.

## Build locally

```sh
scripts/build.sh lunagc-7.0            # builds grasscutter:lunagc-7.0
scripts/build.sh lunagc-7.0 my/image   # builds my/image:lunagc-7.0
```

The build downloads the archive (300 to 600 MB) and needs about 8 GB of free
disk while it unpacks.

## Add a new archive

The weekly `check` workflow fails when NotThorny publishes an archive that
`variants.json` lacks, or when a known archive's sha256 changes. To add one:

1. Run `scripts/check-variants.sh` to see the new asset and its digest. When
   the API shows no digest, compute it:
   `curl -fsSL <asset-url> | sha256sum`.
2. Add an entry to `variants.json` with its `tag`, `release`, `asset` and
   `sha256`. Move `latest` to it when it is the newest game version.
3. Build it with `scripts/build.sh <tag>` and start it once against MongoDB.
4. Push to `main`. The `build` workflow publishes every variant; to publish
   only some, run it by hand with their tags.

## Build workflow

`.github/workflows/build.yml` builds each variant in its own job for
`linux/amd64` and `linux/arm64` and pushes to Docker Hub as `miti99`. It needs
the repository secret `DOCKERHUB_TOKEN`, a Docker Hub access token with
read and write scope.
