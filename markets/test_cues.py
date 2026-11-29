import unittest
from markets.cues import *


class Review(unittest.TestCase):
    def test_cues(self):
        cues=[('00:01','golden'),('00:02','GOLD'),('00:04','price and gold price')]
        self.assertEqual(list(locate(cues,'gold price')),[('00:02','00:04','GOLD price'),('00:04','00:04','gold price')])
        self.assertEqual(len(list(locate(cues,'gold'))),2)
