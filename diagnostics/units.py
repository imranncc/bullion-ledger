from diagnostics.observe import observe, rejected
from markets.moves import change




def yield_move(left,right):
    v,u=change(left*100,right*100,'rate_pct')
    return round(v,5),u


observe('Normalize decimal yields before comparing percentage rates', [yield_move(.04,.0425),yield_move(0,-.001)], [[25, 'bp'], [-10, 'bp']])


def direction(a,b):
    v,_=change(a,b,'price')
    return 'flat' if not v else 'up' if v>0 else 'down'


observe('Prevent direction labels from masking flat closes', [direction(10,10),direction(10,9),direction(9,10)], ['flat', 'down', 'up'])


def tiny(a,b):
    v,u=change(a,b,'price')
    return round(v,2),v>0


observe('Keep unrounded moves when testing a claimed direction', [tiny(100,100.001),tiny(100,100)], [[0, True], [0, False]])


def paired(a,b):
    if a[1]!=b[1]:return None
    return change(a[0],b[0],a[1])


observe('Reject comparisons across incompatible measurement units', [paired((4,'rate_pct'),(5,'price')),paired((4,'price'),(5,'price'))], [None, [25, 'percent']])
