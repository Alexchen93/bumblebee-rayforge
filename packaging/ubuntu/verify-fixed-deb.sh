#!/bin/bash
# Offline package and launcher checks; does not open a device or launch the GUI.
set -eu
if [ "$#" -ne 2 ]; then
    printf 'Usage: %s UPSTREAM_DEB FIXED_DEB\n' "$0" >&2
    exit 2
fi
upstream=$(realpath "$1")
fixed=$(realpath "$2")
printf '%s  %s\n' '799b69d020202a7eb3260cdd57919e3ee1c167693372efaf63e8a31bd57b7fd8' "$upstream" | sha256sum --check --status
checkdir=$(mktemp -d "${TMPDIR:-/tmp}/rayforge-verify.XXXXXXXX")
trap 'rm -rf "$checkdir"' EXIT
dpkg-deb -R "$upstream" "$checkdir/original"
dpkg-deb -R "$fixed" "$checkdir/fixed"
(cd "$checkdir/fixed" && md5sum -c DEBIAN/md5sums --quiet)
/usr/bin/python3 - "$checkdir" <<'PY'
import hashlib, stat, sys
from pathlib import Path
base = Path(sys.argv[1])
def scan(root):
    result = {}
    for p in root.rglob('*'):
        rel = p.relative_to(root)
        if rel.parts[0] == 'DEBIAN':
            continue
        s = p.lstat()
        if p.is_symlink():
            value = ('symlink', stat.S_IMODE(s.st_mode), str(p.readlink()))
        elif p.is_file():
            value = ('file', stat.S_IMODE(s.st_mode), hashlib.sha256(p.read_bytes()).hexdigest())
        else:
            value = ('directory', stat.S_IMODE(s.st_mode))
        result[str(rel)] = value
    return result
a, b = scan(base / 'original'), scan(base / 'fixed')
assert [k for k in sorted(a.keys() | b.keys()) if a.get(k) != b.get(k)] == ['usr/bin/rayforge']
old_launcher = (base / 'original/usr/bin/rayforge').read_bytes()
new_launcher = (base / 'fixed/usr/bin/rayforge').read_bytes()
assert new_launcher == old_launcher.replace(b'#!/usr/bin/python3\n', b'#!/usr/bin/python3 -s\n', 1)
for name in ('postinst', 'prerm', 'postrm'):
    assert (base / 'original/DEBIAN' / name).read_bytes() == (base / 'fixed/DEBIAN' / name).read_bytes()
old = (base / 'original/DEBIAN/control').read_text()
new = (base / 'fixed/DEBIAN/control').read_text()
assert old.replace('Version: 1.14.0-1~ppa1~noble1\n', 'Version: 1.14.0-1~ppa1~noble1+packscope1\n') == new
print('Payload, maintenance scripts, metadata and checksums verified.')
PY
pyver=$(/usr/bin/python3 -c 'import sys; print(f"{sys.version_info.major}.{sys.version_info.minor}")')
mkdir -p "$checkdir/user/lib/python$pyver/site-packages/numpy" "$checkdir/hook" "$checkdir/config" "$checkdir/cache" "$checkdir/state" "$checkdir/data"
printf 'raise RuntimeError("USER_SITE_NUMPY_INJECTED")\n' > "$checkdir/user/lib/python$pyver/site-packages/numpy/__init__.py"
cat > "$checkdir/hook/sitecustomize.py" <<'PY'
import os
try:
    import numpy
    print('numpy source:', numpy.__file__)
except Exception as exc:
    print('site probe:', str(exc), flush=True)
    os._exit(71)
PY
set +e
env -u PYTHONNOUSERSITE PYTHONDONTWRITEBYTECODE=1 PYTHONUSERBASE="$checkdir/user" PYTHONPATH="$checkdir/hook:$checkdir/original/usr/lib/python3/dist-packages" XDG_STATE_HOME="$checkdir/state" XDG_CACHE_HOME="$checkdir/cache" XDG_DATA_HOME="$checkdir/data" timeout 20 "$checkdir/original/usr/bin/rayforge" --config "$checkdir/config" --version > "$checkdir/original.out" 2>&1
old_rc=$?
set -e
if [ "$old_rc" -ne 71 ] || ! grep -q 'USER_SITE_NUMPY_INJECTED' "$checkdir/original.out"; then
    cat "$checkdir/original.out" >&2
    printf 'Failed to reproduce the original user-site conflict.\n' >&2
    exit 1
fi
env -u PYTHONNOUSERSITE PYTHONDONTWRITEBYTECODE=1 PYTHONUSERBASE="$checkdir/user" PYTHONPATH="$checkdir/hook:$checkdir/fixed/usr/lib/python3/dist-packages" XDG_STATE_HOME="$checkdir/state" XDG_CACHE_HOME="$checkdir/cache" XDG_DATA_HOME="$checkdir/data" timeout 20 "$checkdir/fixed/usr/bin/rayforge" --config "$checkdir/config" --version
printf 'User-site isolation verified.\n'
