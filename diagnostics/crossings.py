from diagnostics.observe import observe, rejected
from markets.bands import crossings, ranges, BANDS

def points(ratios):
    return [dict(month=f'2026-{i:02}',gsr=v) for i,v in enumerate(ratios,1)]


def cycles(rows):
    hits=list(crossings(rows,80,60))
    return len(hits)//2,hits[-1][0] if len(hits)%2 else None


observe('Separate complete rotation cycles from an open leg', [cycles(points([80,60,90])),cycles(points([81,61,59]))], [[1, '2026-03'], [1, None]])


def counts(rows):
    return [len(list(crossings(rows,hi,lo))) for hi,lo in BANDS]


observe('Compare all recovered bands on one observation set', [counts(points([80,70,91,79,70,100,60])),counts(points([50]))], [[2, 6, 4, 4, 2], [0, 0, 0, 0, 0]])


def peaks(rows):
    return {year:[p['month'] for p in rows if p['month'][:4]==year and p['gsr']==high['gsr']] for year,low,high in ranges(rows)}


observe('Show annual ties instead of silently choosing the first', [peaks(points([90,81,90])),peaks([])], [{'2026': ['2026-01', '2026-03']}, {}])


def edge(value):
    return round(value,2),len(list(crossings(points([value]),80,60)))


observe('Keep rounded ratios out of threshold comparisons', [edge(79.9999),edge(80)], [[80, 0], [80, 1]])
