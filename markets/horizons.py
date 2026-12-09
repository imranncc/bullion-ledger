from bisect import bisect_right


def windows(series,signals,horizon,spaced=False):
    if horizon not in (1,5,20):
        raise ValueError('Unsupported window')
    days=sorted(series)
    last=-1
    for day,sign in sorted(signals.items()):
        if sign is None:
            continue
        if sign not in (-1,1):
            raise ValueError('Invalid sign')
        start=bisect_right(days,day)
        if start+max(5,horizon)>=len(days) or (spaced and start<=last):
            continue
        end=start+horizon
        change=series[days[end]]/series[days[start]]-1
        last=end
        yield dict(upload=day,start=days[start],end=days[end],change=change,aligned=sign*change>0,up=change>0)
