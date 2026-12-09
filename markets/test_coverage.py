import unittest
from markets.coverage import *


class Review(unittest.TestCase):
    def test_coverage(self):
        r=report(['a','b'],['a','b'],['a','b'],{'a':['checked','open'],'b':['unresolved']})
        self.assertEqual((r['pending_notes'],r['open_claims']),(0,2))
        with self.assertRaises(ValueError): report(['a'],[],['a'],{})
