from diagnostics.observe import observe, rejected
from markets.moves import change




def yield_move(left,right):
    v,u=change(left*100,right*100,'rate_pct')
    return round(v,5),u


observe('Normalize decimal yields before comparing percentage rates', [yield_move(.04,.0425),yield_move(0,-.001)], [[25, 'bp'], [-10, 'bp']])
