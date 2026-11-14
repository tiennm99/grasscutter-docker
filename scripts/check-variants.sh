#!/bin/sh
# Compare NotThorny's AIO release assets with variants.json. Lists archives
# not mapped to a tag yet and mapped archives whose sha256 changed upstream.
# Exits 1 when anything needs attention. Needs gh and jq.
set -eu

cd "$(dirname "$0")/.."
repo=NotThorny/Grasscutter
status=0

for release in culti-aio archive; do
	gh api "repos/$repo/releases/tags/$release" \
		--jq '.assets[] | select(.name | test("\\.(zip|rar|7z)$")) | [.name, (.digest // "" | sub("^sha256:"; ""))] | @tsv' |
		while IFS='	' read -r asset digest; do
			known=$(jq -r --arg a "$asset" '[.variants[] | select(.asset == $a)] | first | .sha256 // empty' variants.json)
			if [ -z "$known" ]; then
				echo "new:     $release/$asset ${digest:-(no digest)}"
				exit 1
			elif [ -n "$digest" ] && [ "$digest" != "$known" ]; then
				echo "changed: $release/$asset $digest"
				exit 1
			fi
		done || status=1
done

[ "$status" -eq 0 ] && echo "variants.json covers every AIO archive"
exit "$status"
