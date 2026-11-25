from datetime import date


def definitions(month):
    date.fromisoformat(month+'-01')
    gold = 'spot average' if month >= '2025-06' else 'afternoon fixing'
    silver = ('unrefined' if month < '1962-01' else
              'earlier reference' if month < '1976-07' else 'afternoon fixing')
    return gold,silver


def changes(rows):
    previous = None
    for row in rows:
        current = definitions(row['month'])
        if previous is not None and previous != current:
            yield row['month'],previous,current
        previous = current
