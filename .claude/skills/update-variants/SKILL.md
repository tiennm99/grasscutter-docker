---
name: update-variants
description: Check NotThorny/Grasscutter for new or changed AIO archives and add them to variants.json as new image tags, with a local build and smoke test before pushing. Use when asked to check or update NotThorny releases, add a new Grasscutter or LunaGC version, or when the weekly check workflow fails.
---

# Update variants from NotThorny releases

Every image tag comes from one entry in `variants.json`. This procedure finds
archives NotThorny published since the last update and turns each into a
tested entry.

## 1. Find what changed

```sh
git pull --ff-only
sh scripts/check-variants.sh
```

It prints one line per finding and exits 0 when there is nothing to do; then
report that and stop.

- `release: <name> is not scanned`: NotThorny made a new release. Add it to
  `releases` in `scripts/check-variants.sh` and run the script again.
- `new: <release>/<asset> <sha256>`: an archive with no tag yet. Go to step 2.
- `changed: <release>/<asset> <sha256>`: NotThorny replaced an archive in
  place. Find out what changed (`gh release view <release> -R NotThorny/Grasscutter`,
  the asset's `updated_at` in `gh api repos/NotThorny/Grasscutter/releases/tags/<release>`).
  When the game version is the same, update that entry's `sha256` and go to
  step 4 for its tag. When the version moved, keep the old tag only if another
  asset still provides it; otherwise rename the entry's `tag` to the new
  version and treat it as new.

## 2. Name the tag

The tag is `<family>-<game version>`, in lower case, with a dot in the
version. Match the asset name to a family:

| Asset name | Tag |
| --- | --- |
| `GrasscutterLunaGC<NN>.zip` | `lunagc-<N.N>` |
| `UnknownAnimeGamePS<NN>.zip` | `unknownanimegameps-<N.N>` |
| `GrasscutterCulti<N.N>.zip`, `GrasscutterCulti.zip` | `grasscutter-culti-<N.N>` |
| `GrasscutterQuests.zip` | `grasscutter-quests-<N.N>` |
| `Grasscutter<N.N>.zip`, `Grasscutter<NN>.zip`, `.rar` | `grasscutter-<N.N>` |

A new family gets a new prefix in the same style and a row in the family
table of `docs/variants.md`.

When the name carries no version, read it from the release notes or from
the server jar of the image built in step 4 (prints, for example, `7.0.0`):

```sh
c=$(docker create gc-update:<tag>) && docker cp -q "$c":/app/grasscutter.jar ./gc.jar && docker rm "$c" >/dev/null
unzip -p gc.jar emu/grasscutter/GameConstants.class | strings | grep -E '^[0-9]+\.[0-9]+(\.[0-9]+)?$'
rm gc.jar
```

Run it in a scratch folder outside the repo.

When the API shows no sha256 for the asset, compute it:
`curl -fsSL <asset-url> | sha256sum`. The asset URL is
`https://github.com/NotThorny/Grasscutter/releases/download/<release>/<asset>`.

## 3. Edit variants.json

- Add `{tag, release, asset, sha256}` to `variants`, keeping the list in
  `sort -V` order of `tag`.
- Move `latest` to the new tag when it targets a newer game version than the
  current `latest`.
- When another variant already ends in the same game version, the short tag
  (such as `7.0`) needs a choice: add `"<version>": "<tag>"` to `aliases`.
  Prefer the build Cultivation offers for that version (the `culti-aio`
  release, LunaGC for 5.0 and later); when that is unclear, ask the user.
- Check the result: `jq -f scripts/tags.jq variants.json | jq -r '.[].tags | join(" ")'`.
  It fails with a message when a shared version lacks an alias.

## 4. Build and smoke-test each new or changed tag

```sh
scripts/build.sh <tag> gc-update
sh scripts/smoke-test.sh gc-update:<tag>
```

The build needs about 8 GB of free disk. The smoke test starts the image
against a throwaway MongoDB and passes when the server reaches `Done!`,
dispatch answers 200 and an account lands in MongoDB.

When `docker/prepare.sh` cannot lay out the new archive, fix the script for
the new layout, then also rebuild and smoke-test one existing zip variant
(`lunagc-7.0`) and one rar variant (`grasscutter-3.2`) so older layouts keep
working.

Afterwards remove the test images:
`docker image ls gc-update --format '{{.Repository}}:{{.Tag}}' | xargs -r docker rmi`.

## 5. Lint, commit and push

```sh
shellcheck -s sh docker/*.sh scripts/*.sh
uvx yamllint --strict .
docker run --rm -i -v "$PWD/.hadolint.yaml:/.config/hadolint.yaml:ro" hadolint/hadolint:latest < Dockerfile
```

Commit as `feat: add <tag>` (or `fix: update <tag> archive digest`) and push
to `main`. The push runs the `build` workflow, which republishes every tag;
watch it with `gh run watch` until it is green, and report the new tags,
including the short and `latest` tags `scripts/tags.jq` gives them.
