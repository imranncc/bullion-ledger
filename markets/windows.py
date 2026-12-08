from .frequency import events


def study(rows,start,lower,upper):
    sample = [row for row in rows if row['month'] >= start]
    if not sample or sample[0]['month'] != start:
        raise ValueError('Missing initial month')
    months = [row['month'] for row in sample]
    if months != sorted(set(months)):
        raise ValueError('Require ordered months')
    hits = list(events(sample,lower,upper))
    return dict(start=start,observations=len(sample),events=hits,
                resets=[dict(month=m,shift_pct=abs(s-10),silver_change_pct=100*(10/s-1)) for m,s in hits])
