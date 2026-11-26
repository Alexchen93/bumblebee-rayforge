#!/bin/bash
# Apply a narrowly scoped Ruida setup fix to the verified +packscope1 deb.
set -eu
if [ "$#" -ne 2 ]; then
    printf 'Usage: %s PACKSCOPE1_DEB OUTPUT_DIRECTORY\n' "$0" >&2
    exit 2
fi
previous=$(realpath "$1")
output_dir=$(realpath "$2")
script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
expected_sha='1acdfe2295b557a13c603602c7ab7c9de64487d207a03ed4db01fbb01aaf288f'
printf '%s  %s\n' "$expected_sha" "$previous" | sha256sum --check --status || { printf 'Unexpected input package hash\n' >&2; exit 1; }
test "$(dpkg-deb -f "$previous" Package)" = rayforge
test "$(dpkg-deb -f "$previous" Version)" = '1.14.0-1~ppa1~noble1+packscope1'
test "$(dpkg-deb -f "$previous" Architecture)" = amd64
revision='1.14.0-1~ppa1~noble1+packscope2'
dpkg --compare-versions "$revision" gt '1.14.0-1~ppa1~noble1+packscope1'
stage=$(mktemp -d "${TMPDIR:-/tmp}/rayforge-ruida-deb.XXXXXXXX")
trap 'rm -rf "$stage"' EXIT
dpkg-deb -R "$previous" "$stage/tree"
patch -d "$stage/tree" -p1 --batch --fuzz=0 < "$script_dir/patches/ruida-no-background-speed-seed.patch"
sed -i "s/^Version: 1\.14\.0-1~ppa1~noble1+packscope1$/Version: $revision/" "$stage/tree/DEBIAN/control"
grep -Fx "Version: $revision" "$stage/tree/DEBIAN/control" >/dev/null
(
    cd "$stage/tree"
    find . -type f ! -path './DEBIAN/*' -printf '%P\0' | LC_ALL=C sort -z | xargs -0 md5sum > DEBIAN/md5sums
)
export SOURCE_DATE_EPOCH="${SOURCE_DATE_EPOCH:-1794650520}"
artifact="$output_dir/rayforge_${revision}_amd64.deb"
dpkg-deb --root-owner-group -Zxz -z6 --build "$stage/tree" "$artifact"
printf 'Built: %s\n' "$artifact"
