#!/bin/bash
# Verify payload diff, metadata, checksum and mocked Ruida setup regression.
# No device is opened and no GUI is launched.
set -eu
if [ "$#" -ne 2 ]; then
    printf 'Usage: %s PACKSCOPE1_DEB PACKSCOPE2_DEB\n' "$0" >&2
    exit 2
fi
old=$(realpath "$1")
new=$(realpath "$2")
script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
printf '%s  %s\n' '1acdfe2295b557a13c603602c7ab7c9de64487d207a03ed4db01fbb01aaf288f' "$old" | sha256sum --check --status
checkdir=$(mktemp -d "${TMPDIR:-/tmp}/rayforge-ruida-verify.XXXXXXXX")
trap 'rm -rf "$checkdir"' EXIT
dpkg-deb -R "$old" "$checkdir/old"
dpkg-deb -R "$new" "$checkdir/new"
(cd "$checkdir/new" && md5sum -c DEBIAN/md5sums --quiet)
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
        mode = stat.S_IMODE(p.lstat().st_mode)
        if p.is_symlink():
            value = ('symlink', mode, str(p.readlink()))
        elif p.is_file():
            value = ('file', mode, hashlib.sha256(p.read_bytes()).hexdigest())
        else:
            value = ('dir', mode)
        result[str(rel)] = value
    return result
a, b = scan(base/'old'), scan(base/'new')
changed = [k for k in sorted(a.keys() | b.keys()) if a.get(k) != b.get(k)]
expected = 'usr/lib/python3/dist-packages/rayforge/machine/driver/ruidarpa/rpa_adapter.py'
assert changed == [expected], changed
old_code = (base/'old'/expected).read_text()
new_code = (base/'new'/expected).read_text()
assert old_code.count('        self._seed_machine_speed_defaults()\n') == 1
assert old_code.replace('        self._seed_machine_speed_defaults()\n', '', 1) == new_code
assert (base/'new/usr/bin/rayforge').read_bytes().startswith(b'#!/usr/bin/python3 -s\n')
for name in ('postinst', 'prerm', 'postrm'):
    assert (base/'old/DEBIAN'/name).read_bytes() == (base/'new/DEBIAN'/name).read_bytes()
old_control = (base/'old/DEBIAN/control').read_text()
new_control = (base/'new/DEBIAN/control').read_text()
assert old_control.replace('Version: 1.14.0-1~ppa1~noble1+packscope1\n', 'Version: 1.14.0-1~ppa1~noble1+packscope2\n') == new_control
print('One-line payload change, launcher, scripts, metadata and checksums verified.')
PY
mkdir -p "$checkdir/config" "$checkdir/cache" "$checkdir/state" "$checkdir/data"
set +e
env PYTHONDONTWRITEBYTECODE=1 PYTHONPATH="$checkdir/old/usr/lib/python3/dist-packages" XDG_CONFIG_HOME="$checkdir/config" XDG_CACHE_HOME="$checkdir/cache" XDG_STATE_HOME="$checkdir/state" XDG_DATA_HOME="$checkdir/data" /usr/bin/python3 -s "$script_dir/test-ruida-setup.py" > "$checkdir/old-test.log" 2>&1
old_rc=$?
set -e
if [ "$old_rc" -eq 0 ] || ! grep -q 'SPEED_SEED_CALLED' "$checkdir/old-test.log"; then
    cat "$checkdir/old-test.log" >&2
    printf 'Original regression did not reproduce.\n' >&2
    exit 1
fi
env PYTHONDONTWRITEBYTECODE=1 PYTHONPATH="$checkdir/new/usr/lib/python3/dist-packages" XDG_CONFIG_HOME="$checkdir/config" XDG_CACHE_HOME="$checkdir/cache" XDG_STATE_HOME="$checkdir/state" XDG_DATA_HOME="$checkdir/data" /usr/bin/python3 -s "$script_dir/test-ruida-setup.py"
printf 'Mocked Ruida setup regression verified (no device or GUI).\n'
