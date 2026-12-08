from diagnostics.observe import observe, rejected
from markets.averages import monthly_pairs




def matched(g,s):
    return sorted(g.keys()&s.keys()),sorted(g.keys()-s.keys()),sorted(s.keys()-g.keys())


observe('Expose the dates dropped by paired sampling', [matched({'01':5,'02':6},{'02':7,'03':8})], [[['02'], ['01'], ['03']]])


def bias(pairs):
    daily=sum(g/s for g,s in pairs)/len(pairs)
    monthly=sum(g for g,s in pairs)/sum(s for g,s in pairs)
    return round(daily-monthly,4)


observe('Report the gap between two ratio estimators', [bias([(2000,20),(2000,30)]),bias([(2000,25),(2200,25)])], [3.3333, 0])
