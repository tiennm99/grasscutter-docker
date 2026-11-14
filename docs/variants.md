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

The number in a tag is the game version the server targets; the client must
match it.

## Short tags

Every game version also has a short tag, such as `miti99/grasscutter:7.0`,
`:6.6` or `:5.0`, which points at that version's build. Pick a full tag only
for a build the short tag does not cover.

- The short tag comes from the number at the end of the full tag:
  `lunagc-7.0` is published as `7.0` too. `grasscutter-2.8-dev` has none.
- When two builds target the same version, `aliases` in `variants.json` names
  the one the short tag points at: `3.7` is `grasscutter-culti-3.7` and `4.0`
  is `grasscutter-culti-4.0`. `grasscutter-3.7` and `grasscutter-quests-4.0`
  keep only their full tags.
- `latest` points at the variant named by `latest` in `variants.json`,
  currently `lunagc-7.0`.

[`scripts/tags.jq`](../scripts/tags.jq) works out these tags, and fails when a
shared version has no entry in `aliases`. To list them:
`jq -f scripts/tags.jq variants.json | jq -r '.[].tags | join(" ")'`.

## Build locally

```sh
scripts/build.sh 7.0                   # builds grasscutter:lunagc-7.0, :7.0 and :latest
scripts/build.sh lunagc-7.0 my/image   # the same tags on my/image
```

The build downloads the archive (300 to 600 MB) and needs about 8 GB of free
disk while it unpacks.

## Add a new archive

The weekly `check` workflow fails when NotThorny publishes an archive that
`variants.json` lacks, when a known archive's sha256 changes, or when
NotThorny adds a release the check does not scan. Agents follow the
`update-variants` skill in `.claude/skills/`. To add one by hand:

1. Run `scripts/check-variants.sh` to see the new asset and its digest. When
   the API shows no digest, compute it:
   `curl -fsSL <asset-url> | sha256sum`.
2. Add an entry to `variants.json` with its `tag`, `release`, `asset` and
   `sha256`. Move `latest` to it when it is the newest game version. When its
   game version already has a build, set `aliases` for that version.
3. Build it with `scripts/build.sh <tag>` and test it with
   `scripts/smoke-test.sh grasscutter:<tag>`, which starts it against a
   throwaway MongoDB and checks dispatch and account creation.
4. Push to `main`. The `build` workflow publishes every variant; to publish
   only some, run it by hand with their full or short tags.

## Build workflow

`.github/workflows/build.yml` builds each variant in its own job for
`linux/amd64` and `linux/arm64` and pushes to Docker Hub as `miti99`. It needs
the repository secret `DOCKERHUB_TOKEN`, a Docker Hub access token with
read and write scope.

`.github/workflows/dockerhub.yml` copies this GitHub repo's description,
`README.md` and topics to the Docker Hub repository, using the
`dockerhub-metadata` action from `tiennm99/docker-images`. Topics that match a
[Docker Hub category](https://hub.docker.com/v2/categories) slug, at most 3,
become its categories; the description must stay within 100 characters. It
runs when `README.md` changes on `main`; after editing the description or
topics on GitHub, run it by hand: `gh workflow run dockerhub`.
