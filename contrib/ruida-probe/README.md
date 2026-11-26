# Ruida status probe

A small Linux command-line diagnostic that uses `ruida-pa` 0.24.0, the same Ruida driver library included in Rayforge 1.14.0, to query a compatible controller over a USB serial port. It is a standalone helper and is not an official Rayforge add-on.

**Before connecting, confirm the laser is idle and no other software is connected to its port.** Opening or closing a serial port can change RTS/DTR and affect some controllers. This helper does not provide cutting, movement, homing, reset, or setting-write operations. The library automatically sends read queries for card ID, status, position, bed size, machine features and board version. It may retry opening after a failed initial attempt. Hardware and firmware responses can vary.

## Install and run

Requires Linux, Python 3.10 or later, `ruida-pa` 0.24.0 and pySerial. In a virtual environment:

```sh
python3 -m venv .venv
. .venv/bin/activate
python -m pip install -r requirements.txt
python ruida_probe.py --port /dev/ttyUSB0 --idle-confirmed
```

Select the correct port for your machine. `/dev/serial/by-id/...` can be used when its path contains no colon; colons are rejected because the upstream library interprets them as VID:PID. The current user must have read and write permission. The helper does not enforce exclusive port access, so close other software before running it. The permission check is not an exclusive lock.

The command outputs a JSON snapshot only after an actual `CARD_ID` reply. Other fields are optional: no value means no reply was received, not that the value is zero. A successful open alone is not reported as successful identification. The 20-second polling deadline does not bound a blocking operating-system open or serial write. SIGINT/SIGTERM request cleanup; forced termination may interrupt cleanup.

## Offline tests

```sh
python -m unittest -v test_ruida_probe
```

The tests use fake drivers and do not open a physical device. This helper has not been validated against every Ruida firmware or machine.

## Attribution and license

This helper is distributed under the MIT license in [LICENSE](LICENSE). It uses [ruida-pa](https://github.com/StevenIsaacs/ruida-pa) (MIT, copyright 2025 Steve Isaacs) as an external dependency, and was developed using [Rayforge 1.14.0](https://github.com/barebaric/rayforge/tree/1.14.0) as a reference. Dependencies retain their own licenses.
