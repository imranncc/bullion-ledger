import unittest
from markets.frequency import events


class Frequency(unittest.TestCase):
    def test_reset(self):
        rows = [dict(month=f'2026-0{i}',gold_usd=2000,silver_usd=s) for i,s in enumerate([21,27,27],1)]
        self.assertEqual(list(events(rows,7.5,12.5)),[('2026-02',12.5)])
        self.assertEqual(list(events(rows,5,15)),[])
        with self.assertRaises(ValueError):
            list(events(rows,10,15))
