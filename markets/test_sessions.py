import unittest
from markets.sessions import *


class Review(unittest.TestCase):
    def test_sessions(self):
        s=bars([('2026-11-13',90,110,99),('2026-11-16',95,120,115)],'2026-11-16')
        self.assertEqual(list(s),['2026-11-13'])
        self.assertFalse(context(s,'2026-11-15')['exact'])
        self.assertIsNone(context(s,'2026-11-12'))
        with self.assertRaises(ValueError): bars([('2026-11-13',90,110,111)],'2026-11-16')
