import unittest
from markets.rangecheck import *


class Review(unittest.TestCase):
    def test_rangecheck(self):
        s={'2026-11-13':(1900,2100,2000)}
        check=lambda token:inspect_price(s,'2026-11-13',token)
        self.assertEqual(check('2.1k'),'inside range')
        self.assertEqual(check('2,101'),'outside range')
        self.assertEqual(check('1300'),'manual outlier')
        self.assertEqual(check('2 million'),'unparsed')
        self.assertEqual(inspect_price(s,'2026-11-14','2000'),'missing session')
