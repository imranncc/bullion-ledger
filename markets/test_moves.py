import unittest
from markets.moves import *


class Review(unittest.TestCase):
    def test_moves(self):
        self.assertEqual(change(4,4.25,'rate_pct'),(25,'bp'))
        self.assertEqual(change(4,4.25,'price'),(6.25,'percent'))
        self.assertEqual(change(-.25,0,'rate_pct'),(25,'bp'))
        with self.assertRaises(ValueError): change(0,1,'price')
