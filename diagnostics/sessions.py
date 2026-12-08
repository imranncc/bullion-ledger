from diagnostics.observe import observe, rejected
from markets.sessions import bars,context
from datetime import date

series={'2026-11-12':(98,105,100),'2026-11-13':(97,103,101)}


def age(day):
    point=context(series,day)
    return (date.fromisoformat(day)-date.fromisoformat(point['day'])).days if point else None


observe('Expose the age of prior-session context', [age('2026-11-15'),age('2026-11-12'),age('2026-01-01')], [2, 0, None])
