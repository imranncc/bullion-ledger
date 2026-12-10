import unittest
from markets.reviewcase import *


class Review(unittest.TestCase):
    def test_reviewcase(self):
        from tempfile import TemporaryDirectory
        with TemporaryDirectory() as root:
            result=examine(Path(root)/'proof')
            self.assertEqual(result['span'],['00:02','00:04'])
            self.assertEqual(result['price'],'inside range')
            self.assertEqual(result['comparisons'][0]['end'],'2026-11-20')
            self.assertEqual(result['pending'],[])
            self.assertEqual(result['coverage']['open_claims'],1)
            with self.assertRaises(FileExistsError): examine(Path(root)/'proof')
