#!/usr/bin/env python3
"""Ruida setup regression; mocked backend, never opens or connects a device."""
from unittest import TestCase, main
from unittest.mock import Mock, patch
from rayforge.machine.driver.ruidarpa import rpa_adapter as module

class SetupRegression(TestCase):
    def adapter(self):
        a = object.__new__(module.RuidaRPAAdapter)
        a._machine = Mock()
        a._seed_machine_speed_defaults = Mock(side_effect=AssertionError('SPEED_SEED_CALLED'))
        a._log_extra = lambda _category: {}
        return a

    def test_direct_usb_setup_does_not_change_speed_or_connect(self):
        a = self.adapter()
        with patch.object(module, 'RpaDirectDriver') as backend:
            a._setup_implementation(connection='usb', usb_device='/dev/NOT-A-DEVICE')
        a._seed_machine_speed_defaults.assert_not_called()
        a._machine.set_max_cut_speed.assert_not_called()
        a._machine.set_max_travel_speed.assert_not_called()
        backend.assert_called_once_with()
        backend.return_value.start.assert_not_called()
        self.assertEqual(a._config['usb_device'], '/dev/NOT-A-DEVICE')
        self.assertIs(a._backend, backend.return_value)

    def test_tui_setup_does_not_change_speed_or_connect(self):
        a = self.adapter()
        with patch.object(module, 'RpaDirectDriver') as backend:
            a._setup_implementation(tui=True)
        a._seed_machine_speed_defaults.assert_not_called()
        backend.assert_not_called()
        self.assertIsNone(a._backend)

if __name__ == '__main__':
    main()
