#!/bin/sh
# Download one NotThorny all-in-one (AIO) archive, verify its sha256 and lay
# it out as a ready-to-run server: grasscutter.jar, lib/, data/, plugins/,
# config.json and an extracted resources/ folder.
#
# Usage: prepare.sh <url> <sha256> <out-dir>
set -eu

url=$1
sha=$2
out=$3

die() {
	echo "prepare: $*" >&2
	exit 1
}

# bsdtar reads the RAR5 archives (unar fails on some of their entries);
# unar reads every zip (bsdtar rejects some as damaged).
extract() {
	mkdir -p "$2"
	if [ "$(head -c 4 "$1")" = "Rar!" ]; then
		bsdtar -xf "$1" -C "$2"
	else
		unar -q -D -o "$2" "$1" >/dev/null
	fi
}

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

echo "prepare: downloading $url"
curl -fsSL --retry 3 --retry-delay 5 -o "$work/aio" "$url"
echo "$sha  $work/aio" | sha256sum -c -

extract "$work/aio" "$work/x"
rm "$work/aio"

# The server jar is the largest grasscutter*.jar outside lib/ and plugins/.
# Its folder is the server root inside the archive.
jar=$(find "$work/x" -type f -iname 'grasscutter*.jar' \
	-not -path '*/lib/*' -not -path '*/plugins/*' -printf '%s %p\n' |
	sort -rn | head -n 1 | cut -d' ' -f2-)
[ -n "$jar" ] || die "no grasscutter*.jar in archive"
src=$(dirname "$jar")

mkdir -p "$out"
mv "$jar" "$out/grasscutter.jar"

# Pick the nested resources archive before the copy below skips archives.
res_zip=$(find "$src" -maxdepth 1 -type f -iname '*.zip' \
	-not -iname '*src*' -printf '%s %p\n' | sort -rn | head -n 1 | cut -d' ' -f2-)

# Copy everything the server needs at runtime; leave out build files, client
# patches, Windows launchers, docs and archives.
find "$src" -mindepth 1 -maxdepth 1 \
	-not -iname '*.zip' -not -iname '*.rar' -not -iname '*.7z' \
	-not -iname '*.cmd' -not -iname '*.bat' -not -iname '*.exe' \
	-not -iname 'gradle*' -not -iname 'src' -not -iname 'docs' -not -iname 'build' \
	-not -iname 'patch' -not -iname 'LICENSE*' -not -iname '*.md' \
	-not -iname '*.py' -not -iname '*.gradle' -not -iname 'install*.sh' \
	-not -iname '*CULTIVATION*' \
	-exec mv -t "$out" {} +

if [ ! -d "$out/resources/ExcelBinOutput" ]; then
	[ -n "$res_zip" ] || die "no resources folder or resources archive found"
	echo "prepare: extracting resources from $(basename "$res_zip")"
	rm -rf "$out/resources"
	extract "$res_zip" "$work/r"
	excel=$(find "$work/r" -maxdepth 5 -type d -name ExcelBinOutput | head -n 1)
	[ -n "$excel" ] || die "no ExcelBinOutput folder in $(basename "$res_zip")"
	mv "$(dirname "$excel")" "$out/resources"
fi

# Some AIO configs point at a resources zip or a Windows path; use the folder.
# Bind ports differ between AIO builds; use upstream's defaults in every image.
# Older configs hold a bare [*], which the server's lenient JSON parser reads
# as ["*"]; quote it so jq can parse the file.
[ -f "$out/config.json" ] || echo '{}' >"$out/config.json"
sed -i 's/\([^"]\)\[\*\]/\1["*"]/g' "$out/config.json"
jq '.folderStructure.resources = "./resources/"
	| .server.http.bindPort = 443
	| .server.game.bindPort = 22102' "$out/config.json" >"$work/config.json"
cat "$work/config.json" >"$out/config.json"

echo "prepare: done"
du -sh "$out"
