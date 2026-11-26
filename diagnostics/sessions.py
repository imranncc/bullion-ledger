from diagnostics.observe import observe, rejected
from markets.sessions import bars,context
from datetime import date

series={'2026-11-12':(98,105,100),'2026-11-13':(97,103,101)}


def age(day):
    point=context(series,day)
    return (date.fromisoformat(day)-date.fromisoformat(point['day'])).days if point else None


observe('Expose the age of prior-session context', [age('2026-11-15'),age('2026-11-12'),age('2026-01-01')], [2, 0, None])


def move(day):
    p=context(series,day)
    return p['bar'][2]-p['previous'] if p and p['exact'] and p['previous'] is not None else None


observe('Separate a missing prior close from zero movement', [move('2026-11-12'),move('2026-11-13'),move('2026-11-14')], [None, 1, None])


def bad(low,high,close):
    return rejected(lambda:bars([('2026-01-01',low,high,close)],'2026-01-02'))


observe('Reject inconsistent daily highs and lows', [bad(10,9,9),bad(10,10,10),bad(0,10,8)], [True, False, True])


def last(cutoff):
    visible=bars([(k,*v) for k,v in series.items()],cutoff)
    return max(visible,default=None)


observe('Keep an incomplete last day outside every comparison', [last('2026-11-12'),last('2026-11-13'),last('2026-11-14')], [None, '2026-11-12', '2026-11-13'])
