"""Regression tests for the Chrome profile picker order (no desktop required)."""
import unittest

import browsers


class ProfileOrderTest(unittest.TestCase):
    def test_numbered_profiles_sort_by_number_and_unnumbered_keep_chrome_order(self):
        entries = [('Default', '1. Patrick'), ('Zeta', 'Zeta'), ('APS', '4. APS'), ('Social', '2. Social'),
                   ('Alpha', 'Alpha'), ('Debug', '3. Debugging'), ('Late', '10. Late')]
        self.assertEqual([name for _, name in browsers.by_number(entries)],
                         ['1. Patrick', '2. Social', '3. Debugging', '4. APS', '10. Late', 'Zeta', 'Alpha'])


if __name__ == '__main__':
    unittest.main()
