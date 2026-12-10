from diagnostics.observe import observe, rejected
from markets.coverage import report




def residual(items,notes,flags):
    return len(set(items)-set(notes)),sum(bool(flags.get(k)) for k in set(notes))


observe('Distinguish untouched items from reviewed residuals', [residual(['a','b'],['a','b'],{'a':'review','b':'source'}),residual(['a','b'],['b'],{})], [[0, 2], [1, 0]])


def states(values):
    result=report(['x'],['x'],['x'],{'x':values})
    return values.count('open'),values.count('unresolved'),result['open_claims']


observe('Separate explicitly open claims from unresolved assertions', [states(['open','checked','unresolved','unresolved'])], [[1, 2, 3]])


def ratio(values):
    return values.count('checked')/len(values) if values else None


observe('Avoid reporting perfect coverage for an empty claim set', [ratio([]),ratio(['checked','open']),ratio(['unresolved'])], [None, 0.5, 0])


def allowed(label):
    return not rejected(lambda:report(['x'],['x'],['x'],{'x':[label]}))


observe('Reject a report containing unsupported review states', [[allowed(x) for x in ['verified','checked','maybe','open']]], [[False, True, False, True]])


def agrees(total,reviewed,remaining,queue):
    return total==reviewed+remaining and remaining==len(queue)==len(set(queue))


observe('Compare publication totals with the saved queue', [agrees(3,2,1,['c']),agrees(3,1,2,['b','b']),agrees(3,2,0,[])], [True, False, False])
