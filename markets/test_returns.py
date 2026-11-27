import unittest
from markets.returns import *


class Review(unittest.TestCase):
    def test_returns(self):
        months=['2025-12','2026-01','2026-02']
        series=dict(raw=dict(zip(months,[100,120,96])),adjusted=dict(zip(months,[100,120,102])))
        values=dict(compare(months,series))
        self.assertEqual(path(values['raw']),(-4,-20))
        self.assertEqual(path(values['adjusted']), (2,-15))
        with self.assertRaises(ValueError): list(compare(months,{'short':{}}))
