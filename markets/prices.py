from datetime import datetime, timezone
import math


def closes(ticker, payload):
    if ticker == 'BTC-USD':
        pairs = ((row[0],row[4]) for row in payload)
    elif ticker in ('GLD','SLV','SPY'):
        chart = payload['chart']['result'][0]
        pairs = zip(chart['timestamp'],chart['indicators']['quote'][0]['close'],strict=True)
    else:
        raise ValueError('Unsupported series')
    result = {}
    for stamp, value in pairs:
        day = datetime.fromtimestamp(stamp,timezone.utc).date().isoformat()
        if day in result or type(value) not in (int,float) or not math.isfinite(value) or value <= 0:
            raise ValueError('Duplicate date or invalid close')
        result[day] = value
    return result


def align(series):
    for day in sorted(set().union(*(s.keys() for s in series.values()))):
        yield day,{k:s.get(day) for k,s in series.items()}
