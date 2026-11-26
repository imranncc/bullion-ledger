from math import isfinite


def change(before,after,unit):
    if not all(map(isfinite,(before,after))):
        raise ValueError('Missing observations')
    if unit=='rate_pct':
        return (after-before)*100,'bp'
    if unit=='price' and min(before,after)>0:
        return (after/before-1)*100,'percent'
    raise ValueError('Expected percentage rates or positive prices')
