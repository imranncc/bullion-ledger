from collections import defaultdict
from datetime import date
from math import isfinite


def monthly_pairs(samples):
    buckets = defaultdict(dict)
    for day,gold,silver in samples:
        key = date.fromisoformat(day).isoformat()
        bucket = buckets[key[:7]]
        if key in bucket or not all(isfinite(x) and x > 0 for x in (gold,silver)):
            raise ValueError('Require one positive pair per date')
        bucket[key] = (gold,silver)
    for month,values in sorted(buckets.items()):
        gold,silver = [sum(column)/len(values) for column in zip(*values.values())]
        yield dict(month=month,gold_usd=gold,silver_usd=silver,gsr=gold/silver,observations=len(values))
