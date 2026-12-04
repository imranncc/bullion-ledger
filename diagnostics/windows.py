from diagnostics.observe import observe, rejected
from markets.horizons import windows
from datetime import date,timedelta

def synthetic(n):
    start=date(2026,1,1)
    return {(start+timedelta(days=i)).isoformat():100+i for i in range(n)}


def eligibility(series,day,sign,h):
    if sign is None:return 'conflict'
    remaining=sum(d>day for d in series)
    if not remaining:return 'no next close'
    return 'ready' if remaining>max(h,5) else 'short window'


observe('Report skipped comparisons by eligibility reason', [[eligibility(synthetic(8),d,s,1) for d,s in [('2026-01-01',1),('2026-01-03',1),('2026-01-09',1),('2026-01-01',None)]]], [['ready', 'short window', 'no next close', 'conflict']])


def baseline(rows):
    return len(rows),sum(r['aligned'] for r in rows),sum(r['up'] for r in rows),sum(r['change']==0 for r in rows)


observe('Match the baseline to the same eligible observations', [baseline(list(windows(synthetic(9),{'2026-01-01':-1,'2026-01-02':1},5)))], [[2, 1, 2, 0]])


def horizons(series,signals):
    return [len(list(windows(series,signals,h))) for h in (1,5,20)]


observe('Show the sensitivity of coverage to horizon length', [horizons(synthetic(23),dict.fromkeys(list(synthetic(5)),1))], [[5, 5, 2]])


def spacing(series,days):
    return [[r['upload'] for r in windows(series,dict.fromkeys(days,1),5,spaced)] for spaced in (False,True)]


observe('Exclude overlapping exposures that share an endpoint', [spacing(synthetic(16),['2026-01-01','2026-01-06','2026-01-07'])], [[['2026-01-01', '2026-01-06', '2026-01-07'], ['2026-01-01', '2026-01-07']]])


def last(series):
    return list(windows(series,{max(series):1},1))


observe('Keep an upload at the last available close unscored', [last(synthetic(8))], [[]])
