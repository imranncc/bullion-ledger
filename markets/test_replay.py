import unittest
from markets.replay import *


class Review(unittest.TestCase):
    def test_replay(self):
        p=replay()
        self.assertEqual(p['narrow']['events'],[('2025-06',12.5)])
        self.assertFalse(p['wide']['events'] or p['later']['events'])
        self.assertEqual(p['definitions'][0][0],'2025-06')
        self.assertAlmostEqual(p['ratio'],2000/27)
        self.assertEqual(p['paths']['gold_usd'],(0,0))
        self.assertEqual(len(p['bands']),5)
