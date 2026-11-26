#!/bin/bash
# Repackage the verified upstream Rayforge 1.14.0 noble package, changing
# only the launcher shebang, package revision, and derived md5sums.
set -eu
if [ "$#" -ne 2 ]; then
    printf 'Usage: %s UPSTREAM_DEB OUTPUT_DIRECTORY\n' "$0" >&2
    exit 2
fi
upstream_deb=$(realpath "$1")
output_dir=$(realpath "$2")
expected_sha='799b69d020202a7eb3260cdd57919e3ee1c167693372efaf63e8a31bd57b7fd8'
printf '%s  %s\n' "$expected_sha" "$upstream_deb" | sha256sum --check --status || { printf 'Unexpected upstream package hash\n' >&2; exit 1; }
test "$(dpkg-deb -f "$upstream_deb" Package)" = rayforge
test "$(dpkg-deb -f "$upstream_deb" Version)" = '1.14.0-1~ppa1~noble1'
test "$(dpkg-deb -f "$upstream_deb" Architecture)" = amd64
revision='1.14.0-1~ppa1~noble1+packscope1'
dpkg --compare-versions "$revision" gt '1.14.0-1~ppa1~noble1'
stage=$(mktemp -d "${TMPDIR:-/tmp}/rayforge-deb.XXXXXXXX")
trap 'rm -rf "$stage"' EXIT
dpkg-deb -R "$upstream_deb" "$stage/tree"
launcher="$stage/tree/usr/bin/rayforge"
test "$(head -n1 "$launcher")" = '#!/usr/bin/python3'
sed -i '1s@^#!/usr/bin/python3$@#!/usr/bin/python3 -s@' "$launcher"
sed -i "s/^Version: 1\.14\.0-1~ppa1~noble1$/Version: $revision/" "$stage/tree/DEBIAN/control"
grep -Fx "Version: $revision" "$stage/tree/DEBIAN/control" >/dev/null
(
    cd "$stage/tree"
    find . -type f ! -path './DEBIAN/*' -printf '%P\0' | LC_ALL=C sort -z | xargs -0 md5sum > DEBIAN/md5sums
)
export SOURCE_DATE_EPOCH="${SOURCE_DATE_EPOCH:-1794650520}"
artifact="$output_dir/rayforge_${revision}_amd64.deb"
dpkg-deb --root-owner-group -Zxz -z6 --build "$stage/tree" "$artifact"
printf 'Built: %s\n' "$artifact"
