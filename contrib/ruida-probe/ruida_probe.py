#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Read a Ruida controller's identity and status via ruida-pa.

Opening a serial port can change RTS/DTR and affect a controller. Only run
when the machine is idle, and close other programs that may use the port.
The library sends read queries for card ID, status, position, bed dimensions,
features and board version. No job, jog, homing, reset or settings-write
operations are invoked by this script.
"""
from __future__ import annotations

import argparse
import json
import os
import signal
import stat
import sys
import threading
import time

TIMEOUT_SECONDS = 20.0
FEATURE_GRACE_SECONDS = 3.0
FIELDS = ('CARD_ID', 'MAINBOARD_VERSION', 'BED_SIZE_X', 'BED_SIZE_Y',
          'MACHINE_FEATURES', 'POSITION_X', 'POSITION_Y', 'POSITION_Z',
          'POSITION_U', 'MACHINE_STATUS')


def validate_device(port: str) -> None:
    """Check a Linux device node without opening it."""
    if not port.startswith('/dev/') or ':' in port:
        raise ValueError('Use a Linux /dev/ device path without a colon')
    mode = os.stat(port).st_mode
    if not stat.S_ISCHR(mode):
        raise ValueError('The specified path is not a character device')
    if not os.access(port, os.R_OK | os.W_OK):
        raise PermissionError('Current process lacks read/write access to the port')


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--port', required=True,
                        help='Linux device path, for example /dev/ttyUSB0')
    parser.add_argument('--idle-confirmed', action='store_true',
                        help='Confirm the machine is idle and other software is disconnected')
    args = parser.parse_args(argv)
    if not args.idle_confirmed:
        print('Machine idle state not confirmed; serial port was not opened.', file=sys.stderr)
        return 2
    try:
        validate_device(args.port)
        from ruida_pa.ruidadriver.ruida_driver import RdDriver
    except (OSError, ValueError, ImportError) as exc:
        print(f'Unable to prepare probe: {exc}', file=sys.stderr)
        return 2

    stopped = threading.Event()
    previous = {}

    def request_stop(_signum, _frame):
        stopped.set()

    for sig in (signal.SIGINT, signal.SIGTERM):
        previous[sig] = signal.signal(sig, request_stop)
    driver = RdDriver()
    deadline = time.monotonic() + TIMEOUT_SECONDS
    found_at = None
    snapshot = {}
    try:
        # Transport open alone does not establish that a controller replied.
        if not driver.connect(usb_device=args.port):
            print('Serial port did not open; controller not identified.', file=sys.stderr)
            return 3
        while not stopped.is_set() and time.monotonic() < deadline:
            snapshot = driver.current_status
            if snapshot.get('CARD_ID') is not None:
                if found_at is None:
                    found_at = time.monotonic()
                if (all(snapshot.get(key) is not None for key in
                        ('MAINBOARD_VERSION', 'BED_SIZE_X', 'BED_SIZE_Y')) or
                    time.monotonic() - found_at >= FEATURE_GRACE_SECONDS):
                    break
            stopped.wait(0.1)
        if stopped.is_set():
            print('Probe interrupted.', file=sys.stderr)
            return 130
        if snapshot.get('CARD_ID') is None:
            print('No controller card ID reply before timeout.', file=sys.stderr)
            return 4
        result = {'device': args.port, 'card_id_reply_received': True,
                  'status': {key: snapshot[key] for key in FIELDS if key in snapshot}}
        print(json.dumps(result, ensure_ascii=False, indent=2, default=str))
        return 0
    except Exception as exc:
        print(f'Probe failed: {type(exc).__name__}: {exc}', file=sys.stderr)
        return 1
    finally:
        try:
            driver.disconnect()
        finally:
            for sig, handler in previous.items():
                signal.signal(sig, handler)


if __name__ == '__main__':
    raise SystemExit(main())
