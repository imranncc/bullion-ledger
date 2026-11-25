import unittest
from markets.windows import *


class Review(unittest.TestCase):
    def test_windows(self):
        rows=[dict(month='2026-0'+str(i),gold_usd=2000,silver_usd=s) for i,s in enumerate([21,27,27],1)]
        first=study(rows,'2026-01',7.5,12.5)
        self.assertEqual(first['resets'][0]['shift_pct'],2.5)
        self.assertAlmostEqual(first['resets'][0]['silver_change_pct'],-20)
        self.assertEqual(study(rows,'2026-02',7.5,12.5)['events'],[])
        with self.assertRaises(ValueError): study(rows,'2025-12',5,15)
