from math import isfinite


def compare(months,series):
    if len(months)<2 or months!=sorted(set(months)):
        raise ValueError('Require increasing months')
    serial=[int(m[:4])*12+int(m[5:]) for m in months]
    if any(b-a!=1 for a,b in zip(serial,serial[1:])):
        raise ValueError('Missing month')
    for label,points in series.items():
        if set(points)!=set(months) or not all(isfinite(v) and v>0 for v in points.values()):
            raise ValueError('Unmatched months or invalid close')
        yield label,[(points[y]/points[x]-1)*100 for x,y in zip(months,months[1:])]


def path(changes):
    wealth=peak=1
    drawdown=0
    for value in changes:
        if not isfinite(value) or value < -100:
            raise ValueError('Invalid return')
        wealth*=1+value/100
        peak=max(wealth,peak)
        drawdown=min(drawdown,wealth/peak-1)
    return round((wealth-1)*100,8),round(drawdown*100,8)
