#!/bin/sh
# Compare NotThorny's AIO release assets with variants.json. Lists releases
# this script does not scan, archives not mapped to a tag yet, and mapped
# archives whose sha256 changed upstream.
# Exits 1 when anything needs attention. Needs gh and jq.
set -eu

cd "$(dirname "$0")/.."
repo=NotThorny/Grasscutter
status=0

releases="culti-aio archive"

for release in $(gh api "repos/$repo/releases" --paginate --jq '.[].tag_name'); do
	case " $releases " in
	*" $release "*) ;;
	*)
		echo "release: $release is not scanned; add it to this script"
		status=1
		;;
	esac
done

for release in $releases; do
	gh api "repos/$repo/releases/tags/$release" \
		--jq '.assets[] | select(.name | test("\\.(zip|rar|7z)$")) | [.name, (.digest // "" | sub("^sha256:"; ""))] | @tsv' |
		{
			found=0
			while IFS='	' read -r asset digest; do
				known=$(jq -r --arg a "$asset" '[.variants[] | select(.asset == $a)] | first | .sha256 // empty' variants.json)
				if [ -z "$known" ]; then
					echo "new:     $release/$asset ${digest:-(no digest)}"
					found=1
				elif [ -n "$digest" ] && [ "$digest" != "$known" ]; then
					echo "changed: $release/$asset $digest"
					found=1
				fi
			done
			exit "$found"
		} || status=1
done

[ "$status" -eq 0 ] && echo "variants.json covers every AIO archive"
exit "$status"
