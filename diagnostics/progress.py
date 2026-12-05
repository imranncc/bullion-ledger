from diagnostics.observe import observe, rejected
from markets.queueing import remaining
from tempfile import TemporaryDirectory
from pathlib import Path
import os,json




def merge(old,batch):
    if any(k in old and old[k]!=v for k,v in batch.items()):raise ValueError('Conflict')
    return {**old,**batch}


observe('Append a checkpoint without rewriting earlier decisions', [merge({'a':1},{'b':2}),merge({'a':1},{'a':1}),rejected(lambda:merge({'a':1},{'a':2}))], [{'a': 1, 'b': 2}, {'a': 1}, True])


def checkpoint(finish):
    with TemporaryDirectory() as tmp:
        p=Path(tmp)/'queue.json';p.write_text('["a","b"]')
        new=p.with_suffix('.new');new.write_text('["b"]')
        if finish:os.replace(new,p)
        return json.loads(p.read_text())


observe('Recover the previous queue after an interrupted save', [checkpoint(False),checkpoint(True)], [['a', 'b'], ['b']])


def progress(known,before,after):
    new=set(after)-set(before)
    return sorted(new&set(known)),sorted(new-set(known))


observe('Distinguish new reviews from repeated submissions', [progress(['a','b'],['a'],['a','a','x','b']),progress(['a'],['a'],['a'])], [[['b'], ['x']], [[], []]])


def state(paused,pending,added):
    if paused:return 'paused'
    if not pending:return 'first pass complete'
    return 'stalled' if not added else 'progress'


observe('Keep paused work separate from empty work', [state(True,3,1),state(False,0,1),state(False,4,0)], ['paused', 'first pass complete', 'stalled'])


def outstanding(inventory,done):
    if not set(done)<=set(inventory):raise ValueError('Unknown completion')
    return [k for k in inventory if k not in set(done)]


observe('Reconcile out-of-order batch completions against the inventory', [outstanding(['a','b','c'],['c','a']),rejected(lambda:outstanding(['a'],['b']))], [['b'], True])
