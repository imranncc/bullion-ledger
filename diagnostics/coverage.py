from diagnostics.observe import observe, rejected
from markets.coverage import report




def residual(items,notes,flags):
    return len(set(items)-set(notes)),sum(bool(flags.get(k)) for k in set(notes))


observe('Distinguish untouched items from reviewed residuals', [residual(['a','b'],['a','b'],{'a':'review','b':'source'}),residual(['a','b'],['b'],{})], [[0, 2], [1, 0]])
