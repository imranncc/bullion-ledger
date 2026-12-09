from diagnostics.observe import observe, rejected
from markets.returns import compare,path




def opening(loss):
    return path([-loss,100*loss/(100-loss)])


observe('Include starting wealth in the drawdown peak', [opening(20),opening(50)], [[0, -20], [0, -50]])


def years(pairs):
    from itertools import groupby
    result=[]
    for year,items in groupby(pairs,lambda p:p[0][:4]):
        values=[p[1] for p in items]
        result.append([year,len(values),path(values)[0]])
    return result


observe('Label partial calendar years in compounded results', [years([('2025-12',10),('2026-01',20),('2026-02',-20)])], [[['2025', 1, 10], ['2026', 2, -4]]])


def recovery(levels):
    peak=1;worst=0;trough=back=None;target=1
    for i,x in enumerate(levels):
        peak=max(peak,x)
        if x/peak-1<worst:worst,trough,target,back=x/peak-1,i,peak,None
        elif trough is not None and back is None and x>=target:back=i
    return trough,back


observe('Locate the first drawdown trough and recovery', [recovery([1.2,.9,1.1,1.2]),recovery([.8,.9])], [[1, 3], [0, None]])


def gap(months):
    return rejected(lambda:list(compare(months,{'x':dict.fromkeys(months,100)})))


observe('Reject a missing month across otherwise matching series', [gap(['2025-12','2026-02']),gap(['2025-12','2026-01'])], [True, False])


def loss(amount):
    return path([-amount,50])


observe('Separate a total loss from impossible percentage moves', [loss(100),rejected(lambda:loss(101))], [[-100, -100], True])
