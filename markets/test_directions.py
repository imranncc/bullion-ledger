import unittest
from markets.directions import *


class Review(unittest.TestCase):
    def test_directions(self):
        day='2026-11-13'
        rows=[('gold',day,1)]*3+[('gold',day,-1),('silver',day,-1)]
        self.assertEqual(list(consolidate(rows)),[('gold',day,None),('silver',day,-1)])
        self.assertEqual(len(list(consolidate(rows[:3]))),1)
