from diagnostics.observe import observe, rejected
from markets.rangecheck import inspect_price

day='2026-11-13'
def probe(token):
    return inspect_price({day:(1900,2100,2000)},day,token)


def tails(tokens):
    return [probe(str(v)) for v in tokens]


observe('Retain both tails of the plausibility window', [tails([1300,1301,2699,2700])], [['manual outlier', 'outside range', 'outside range', 'manual outlier']])


def numbers(tokens):
    return [probe(t) for t in tokens]


observe('Recognize grouped thousands without accepting broken commas', [numbers(['$2,000.00','2,00','2.0K'])], [['inside range', 'unparsed', 'inside range']])


def quantity(token,suffix):
    if suffix.lower() in {'days','million','percent','%','years'}:return 'different unit'
    return probe(token)


observe('Quarantine units that resemble a market price', [quantity('2000','days'),quantity('2000','USD'),quantity('2000','%')], ['different unit', 'inside range', 'different unit'])


def distance(value,lo,hi):
    if lo>hi:raise ValueError('Inverted bar')
    return value-min(hi,max(lo,value))


observe('Report the distance outside the nearest range edge', [distance(1890,1900,2100),distance(2100,1900,2100),distance(2105,1900,2100)], [-10, 0, 5])
