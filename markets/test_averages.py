import unittest
from markets.averages import *


class Review(unittest.TestCase):
    def test_averages(self):
        days=[('2026-01-02',2000,20),('2026-01-05',2000,30)]
        point,=monthly_pairs(days)
        self.assertEqual(point['gsr'],80)
        self.assertNotAlmostEqual(point['gsr'],(100+2000/30)/2)
        with self.assertRaises(ValueError): list(monthly_pairs(days*2))
