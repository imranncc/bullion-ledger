from diagnostics.observe import observe, rejected
from markets.frequency import events
from fractions import Fraction




def basket(total,gold,silver):
    if min(total,gold,silver)<=0:return None
    return total*.9/gold,total*.1/silver


observe('Compute implied metal units at a reset', [basket(10000,3000,20),basket(10000,3000,0)], [[3, 50], None])


def drift(start,end):
    return dict(points=end-start,relative=None if not start else round((end/start-1)*100,6))


observe('Distinguish percentage drift from relative drift', [drift(10,12),drift(0,10)], [{'points': 2, 'relative': 20}, {'points': 10, 'relative': None}])


def lower(price):
    rows=[dict(month=m,gold_usd=2000,silver_usd=p) for m,p in [('2026-01',37),('2026-02',price)]]
    return list(events(rows,7.5,12.5))


observe('Exercise the lower reset boundary with exact weights', [lower(27),lower(28)], [[['2026-02', 7.5]], []])


def reversals(prices):
    rows=[dict(month=f'2026-{i:02}',gold_usd=2000,silver_usd=p) for i,p in enumerate(prices,1)]
    return [m for m,value in events(rows,7.5,12.5)]


observe('Track a second breach after the reset basis changes', [reversals([20,40,20]),reversals([20,40,40])], [['2026-02', '2026-03'], ['2026-02']])
