#!/bin/sh
# Build one variant from variants.json into the local Docker image store.
# Usage: scripts/build.sh <tag> [image-name]   (image defaults to grasscutter)
# <tag> is a variant tag or a short one such as 7.0; the image gets every tag
# scripts/tags.jq gives that variant.
set -eu

cd "$(dirname "$0")/.."
tag=${1:?usage: scripts/build.sh <tag> [image-name]}
image=${2:-grasscutter}

variant=$(jq -f scripts/tags.jq variants.json |
	jq -ce --arg t "$tag" 'map(select(.tags | index($t))) | first') || {
	echo "build: unknown tag '$tag'; known tags:" >&2
	jq -f scripts/tags.jq variants.json | jq -r '.[].tags | join(" ")' >&2
	exit 1
}
url="https://github.com/NotThorny/Grasscutter/releases/download/$(echo "$variant" | jq -r '.release + "/" + .asset')"
sha=$(echo "$variant" | jq -r .sha256)

set --
for t in $(echo "$variant" | jq -r '.tags[]'); do set -- "$@" -t "$image:$t"; done

docker build --build-arg AIO_URL="$url" --build-arg AIO_SHA256="$sha" "$@" .
