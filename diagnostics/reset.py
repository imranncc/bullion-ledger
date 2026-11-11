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
