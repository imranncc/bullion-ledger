from diagnostics.observe import observe, rejected
from markets.windows import study

sample=[dict(month=f'2026-{i:02}',gold_usd=2000,silver_usd=p) for i,p in enumerate([21,27,27],1)]


def starts(rows):
    return [(i['month'],len(rows)-n,len(study(rows,i['month'],7.5,12.5)['events'])) for n,i in enumerate(rows)]


observe('Compare every feasible starting month with a fixed end', [starts(sample)], [[['2026-01', 3, 1], ['2026-02', 2, 0], ['2026-03', 1, 0]]])


def invalid(rows):
    return rejected(lambda:study(rows,'2026-01',5,15))


observe('Reject reversed or duplicated study windows', [invalid(sample),invalid(sample+sample[-1:]),invalid(sample[::-1])], [False, True, True])


def exposure(rows):
    run=study(rows,rows[0]['month'],7.5,12.5)
    return len(run['events'])/(len(rows)-1) if len(rows)>1 else None


observe('Report transition exposure instead of annualizing sparse rows', [exposure(sample),exposure(sample[:1])], [0.5, None])


def side(row):
    v=row['silver_change_pct']
    return 'reduced' if v<0 else 'increased' if v>0 else 'unchanged'


observe('Flag the direction of a reset before taking absolute values', [side(study(sample,'2026-01',7.5,12.5)['resets'][0]),side({'silver_change_pct':20})], ['reduced', 'increased'])
