#!/bin/sh
# Build one variant from variants.json into the local Docker image store.
# Usage: scripts/build.sh <tag> [image-name]   (image defaults to grasscutter)
set -eu

cd "$(dirname "$0")/.."
tag=${1:?usage: scripts/build.sh <tag> [image-name]}
image=${2:-grasscutter}

variant=$(jq -ce --arg t "$tag" '.variants[] | select(.tag == $t)' variants.json) || {
	echo "build: unknown tag '$tag'; known tags:" >&2
	jq -r '.variants[].tag' variants.json >&2
	exit 1
}
url="https://github.com/NotThorny/Grasscutter/releases/download/$(echo "$variant" | jq -r '.release + "/" + .asset')"
sha=$(echo "$variant" | jq -r .sha256)

docker build --build-arg AIO_URL="$url" --build-arg AIO_SHA256="$sha" -t "$image:$tag" .
