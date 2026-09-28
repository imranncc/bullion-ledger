"""Count historical crossings. The initial state is gold."""
from itertools import groupby

BANDS = [(80,60),(80,70),(90,70),(90,80),(100,70)]


def ranges(rows):
    for year, group in groupby(rows, lambda row: row['month'][:4]):
        points = list(group)
        yield year, min(points,key=lambda x:x['gsr']), max(points,key=lambda x:x['gsr'])


def crossings(rows, high, low):
    if not high > low > 0:
        raise ValueError('Expected high > low > 0')
    state, previous = 'gold', None
    for row in rows:
        month, ratio = row['month'], row['gsr']
        if month < '2000-01':
            continue
        if state == 'gold' and ratio >= high:
            state = 'silver'
        elif state == 'silver' and ratio <= low:
            state = 'gold'
        else:
            continue
        serial = int(month[:4])*12 + int(month[5:])
        yield month,state,ratio,None if previous is None else serial-previous
        previous = serial
