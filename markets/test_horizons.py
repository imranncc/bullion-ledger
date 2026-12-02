import unittest
from markets.horizons import *


class Review(unittest.TestCase):
    def test_horizons(self):
        days=['2026-11-'+str(n) for n in [12,13,16,17,18,19,20,23,24]]
        series=dict(zip(days,[100,90,100,105,110,90,80,70,60]))
        signals={days[0]:-1,days[1]:-1,days[-3]:1}
        rows=list(windows(series,signals,5))
        self.assertEqual((rows[0]['start'],rows[0]['end']),(days[1],days[6]))
        self.assertEqual((len(rows),len(list(windows(series,signals,5,True)))),(2,1))
        self.assertEqual(len(list(windows(series,signals,1))),2)
        self.assertTrue(rows[0]['aligned'] and not rows[0]['up'])
        self.assertEqual(list(windows(series,signals,20)),[])
