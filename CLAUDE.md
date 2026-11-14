# grasscutter-docker

Builds Docker images of NotThorny's Grasscutter AIO archives (server jar plus
resources) and ships compose examples. Published as `miti99/grasscutter` on
Docker Hub.

- `variants.json` is the only list of image tags; the workflows and
  `scripts/build.sh` read it. Keep the family table in `docs/variants.md` in
  step when a tag family is added.
- `docker/prepare.sh` must handle every archive layout in `variants.json`.
  After changing it, build at least one zip and one rar variant
  (`scripts/build.sh <tag>`) and run `scripts/smoke-test.sh` on each.
- To check NotThorny for new or changed archives and add them, follow the
  `update-variants` skill in `.claude/skills/`.
- Lint before committing: `shellcheck -s sh docker/*.sh scripts/*.sh`,
  `yamllint --strict .`, and hadolint on the Dockerfile.
- Pushing changes to `Dockerfile`, `docker/` or `variants.json` on `main`
  rebuilds and republishes every tag.
