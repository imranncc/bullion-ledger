import unittest
from markets.vintage import *


class Review(unittest.TestCase):
    def test_vintage(self):
        months=['1961-12','1962-01','1976-06','1976-07','2025-05','2025-06']
        self.assertEqual([x[0] for x in changes([dict(month=m) for m in months])],['1962-01','1976-07','2025-06'])
        self.assertEqual(definitions('2025-06')[1],'afternoon fixing')
