from diagnostics.observe import observe, rejected
from markets.frequency import events
from fractions import Fraction




def basket(total,gold,silver):
    if min(total,gold,silver)<=0:return None
    return total*.9/gold,total*.1/silver


observe('Compute implied metal units at a reset', [basket(10000,3000,20),basket(10000,3000,0)], [[3, 50], None])
