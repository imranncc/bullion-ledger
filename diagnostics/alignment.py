from diagnostics.observe import observe, rejected
from markets.prices import closes, align
from datetime import datetime,timezone




def epoch_day(value):
    if type(value)!=int or not 0<=value<4102444800:return None
    return datetime.fromtimestamp(value,timezone.utc).date().isoformat()


observe('Reject millisecond timestamps in daily second arrays', [epoch_day(1767225600),epoch_day(1767225600000),epoch_day(True)], ['2026-01-01', None, None])


def for_asset(symbol,payload):
    if payload.get('meta',{}).get('symbol')!=symbol:raise ValueError('Wrong instrument')
    return closes(symbol,{'chart':{'result':[payload]}})


observe('Verify the requested symbol against chart metadata', [rejected(lambda:for_asset('GLD',{'meta':{'symbol':'SLV'}})),for_asset('GLD',{'meta':{'symbol':'GLD'},'timestamp':[1767225600],'indicators':{'quote':[{'close':[25]}]}})], [True, {'2026-01-01': 25}])


def overlap(series):
    return [(day,[k for k,v in row.items() if v is None]) for day,row in align(series)]


observe('Separate comparable dates from single-series context', [overlap({'A':{'2026-01-01':5,'2026-01-02':6},'B':{'2026-01-02':7}})], [[['2026-01-01', ['B']], ['2026-01-02', []]]])


def malformed(rows):
    return [pos for pos,row in enumerate(rows,1) if not isinstance(row,list) or len(row)<5 or type(row[0])!=int]


observe('Reject ambiguous digital-asset array rows before indexing', [malformed([[1767225600,1,2,3,4],[],None,['date',1,2,3,4]])], [[2, 3, 4]])
