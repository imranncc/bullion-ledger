from diagnostics.observe import observe, rejected
from markets.queueing import remaining
from tempfile import TemporaryDirectory
from pathlib import Path
import os,json




def merge(old,batch):
    if any(k in old and old[k]!=v for k,v in batch.items()):raise ValueError('Conflict')
    return {**old,**batch}


observe('Append a checkpoint without rewriting earlier decisions', [merge({'a':1},{'b':2}),merge({'a':1},{'a':1}),rejected(lambda:merge({'a':1},{'a':2}))], [{'a': 1, 'b': 2}, {'a': 1}, True])
