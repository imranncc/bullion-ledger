from diagnostics.observe import observe, rejected
from markets.windows import study

sample=[dict(month=f'2026-{i:02}',gold_usd=2000,silver_usd=p) for i,p in enumerate([21,27,27],1)]


def starts(rows):
    return [(i['month'],len(rows)-n,len(study(rows,i['month'],7.5,12.5)['events'])) for n,i in enumerate(rows)]


observe('Compare every feasible starting month with a fixed end', [starts(sample)], [[['2026-01', 3, 1], ['2026-02', 2, 0], ['2026-03', 1, 0]]])
