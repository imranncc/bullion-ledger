import unittest
from markets.prices import closes, align

def chart(values):
    return {'chart':{'result':[{'timestamp':[1767225600],'indicators':{'quote':[{'close':values}]}}]}}


class Prices(unittest.TestCase):
    def test_missing(self):
        data = {ticker:closes(ticker,chart([25])) for ticker in ['GLD','SLV','SPY']}
        data['BTC-USD'] = closes('BTC-USD',[[1767312000,1,2,3,44,5]])
        self.assertEqual(list(align(data))[-1],('2026-01-02',dict(GLD=None,SLV=None,SPY=None,**{'BTC-USD':44})))

    def test_bad(self):
        for values in ([None],[1,2],[]):
            with self.assertRaises(ValueError):
                closes('GLD',chart(values))
        with self.assertRaises(ValueError):
            closes('BTC-USD',[[1767312000,1,2,3,44]]*2)
