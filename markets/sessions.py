from datetime import date
from math import isfinite


def bars(rows,cutoff):
    result = {}
    for day,low,high,close in rows:
        date.fromisoformat(day)
        if day >= cutoff:
            continue
        if day in result or not all(isfinite(x) for x in (low,high,close)) or not 0 < low <= close <= high:
            raise ValueError('Invalid session')
        result[day]=(low,high,close)
    return dict(sorted(result.items()))


def context(series,day):
    keys=[k for k in sorted(series) if k<=day]
    if not keys:
        return None
    last=keys[-1]
    return dict(day=last,exact=last==day,bar=series[last],previous=series[keys[-2]][2] if len(keys)>1 else None)
