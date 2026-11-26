"""Offline tests: every driver is a fake; no real serial device is opened."""
import contextlib
import io
import os
import signal
import sys
import types
import unittest
from unittest import mock

import ruida_probe as probe


class FakeDriver:
    def __init__(self, status=None, opened=True, interrupt=False):
        self.current_status = status or {}
        self.opened = opened
        self.interrupt = interrupt
        self.port = None
        self.disconnected = False

    def connect(self, *, usb_device):
        self.port = usb_device
        if self.interrupt:
            os.kill(os.getpid(), signal.SIGINT)
        return self.opened

    def disconnect(self):
        self.disconnected = True


class ProbeTests(unittest.TestCase):
    def run_probe(self, driver, args=None, grace=0):
        root = types.ModuleType('ruida_pa'); root.__path__ = []
        module = types.ModuleType('ruida_pa.ruidadriver'); module.__path__ = []
        leaf = types.ModuleType('ruida_pa.ruidadriver.ruida_driver')
        leaf.RdDriver = lambda: driver
        modules = {'ruida_pa': root, 'ruida_pa.ruidadriver': module,
                   'ruida_pa.ruidadriver.ruida_driver': leaf}
        out, err = io.StringIO(), io.StringIO()
        with mock.patch.dict(sys.modules, modules), \
             mock.patch.object(probe, 'validate_device') as validate, \
             mock.patch.object(probe, 'TIMEOUT_SECONDS', .01), \
             mock.patch.object(probe, 'FEATURE_GRACE_SECONDS', grace), \
             contextlib.redirect_stdout(out), contextlib.redirect_stderr(err):
            code = probe.main(args if args is not None else ['--port', '/dev/test', '--idle-confirmed'])
        return code, out.getvalue(), err.getvalue(), validate

    def test_requires_idle_confirmation_before_access(self):
        driver = FakeDriver()
        code, _, _, validate = self.run_probe(driver, ['--port', '/dev/test'])
        self.assertEqual(code, 2)
        validate.assert_not_called()
        self.assertIsNone(driver.port)

    def test_port_required(self):
        with contextlib.redirect_stderr(io.StringIO()):
            with self.assertRaises(SystemExit) as exc:
                probe.main(['--idle-confirmed'])
        self.assertEqual(exc.exception.code, 2)

    def test_card_id_reply_is_required_and_port_is_forwarded(self):
        driver = FakeDriver({'CARD_ID': (42, 'RDC')})
        code, out, _, _ = self.run_probe(driver)
        self.assertEqual(code, 0)
        self.assertIn('CARD_ID', out)
        self.assertEqual(driver.port, '/dev/test')
        self.assertTrue(driver.disconnected)

    def test_timeout_does_not_claim_success(self):
        driver = FakeDriver()
        code, out, _, _ = self.run_probe(driver)
        self.assertEqual(code, 4)
        self.assertNotIn('card_id_reply_received', out)
        self.assertTrue(driver.disconnected)

    def test_open_failure_disconnects(self):
        driver = FakeDriver(opened=False)
        code, _, _, _ = self.run_probe(driver)
        self.assertEqual(code, 3)
        self.assertTrue(driver.disconnected)

    def test_interrupt_disconnects(self):
        driver = FakeDriver(interrupt=True)
        code, _, _, _ = self.run_probe(driver)
        self.assertEqual(code, 130)
        self.assertTrue(driver.disconnected)

    def test_rejects_colon_and_non_device_path(self):
        for port in ['/tmp/serial', '/dev/path:with-colon']:
            with self.assertRaises(ValueError):
                probe.validate_device(port)

    def test_waits_for_bed_dimensions_after_board_version(self):
        class DelayedDriver(FakeDriver):
            def __init__(self):
                self.reads = 0
                self.opened = True
                self.interrupt = False
                self.port = None
                self.disconnected = False
            @property
            def current_status(self):
                self.reads += 1
                data = {'CARD_ID': (1, 'card'), 'MAINBOARD_VERSION': (2, 'board')}
                if self.reads > 1:
                    data.update(BED_SIZE_X=(100, '100'), BED_SIZE_Y=(200, '200'))
                return data
        driver = DelayedDriver()
        with mock.patch('threading.Event.wait', return_value=False):
            code, out, _, _ = self.run_probe(driver, grace=3)
        self.assertEqual(code, 0)
        self.assertIn('BED_SIZE_X', out)
        self.assertIn('BED_SIZE_Y', out)
        self.assertTrue(driver.disconnected)


if __name__ == '__main__':
    unittest.main()
