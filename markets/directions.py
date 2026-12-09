from collections import defaultdict


def consolidate(entries):
    groups=defaultdict(set)
    for asset,day,sign in entries:
        if sign not in (-1,1):
            raise ValueError('Direction must be signed')
        groups[asset,day].add(sign)
    for (asset,day),signs in sorted(groups.items()):
        yield asset,day,next(iter(signs)) if len(signs)==1 else None
