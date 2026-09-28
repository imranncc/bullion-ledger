import unittest
from markets.bands import crossings, ranges


class Bands(unittest.TestCase):
    def test_gaps(self):
        rows = [dict(month=d,gsr=v) for d,v in [('1999-12',81),('2025-12',80),('2026-01',95),('2026-04',60)]]
        self.assertEqual(list(crossings(rows,80,60)),[('2025-12','silver',80,None),('2026-04','gold',60,4)])
        self.assertEqual(list(ranges(rows))[-1],('2026',rows[3],rows[2]))
        with self.assertRaises(ValueError):
            list(crossings(rows,60,80))
