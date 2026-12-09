from .cues import locate
from .sessions import bars
from .rangecheck import inspect_price
from .coverage import report
from .evidence import register
from .queueing import remaining
from .directions import consolidate
from .horizons import windows
from pathlib import Path


def examine(folder):
    # All observations, captions and labels here are invented.
    days=['2026-11-'+str(n) for n in [12,13,16,17,18,19,20,23]]
    series=bars([(day,1900,2100,2000+i) for i,day in enumerate(days)],'2026-11-23')
    cues=[('00:02','The sample gold'),('00:04','price is 2k')]
    first,last,phrase=next(locate(cues,'gold price'))
    price=inspect_price(series,days[0],cues[1][1].split()[-1])
    signals={day:sign for asset,day,sign in consolidate([('sample',days[0],1),('sample',days[0],1)])}
    comparisons=list(windows({k:v[2] for k,v in series.items()},signals,5))
    items=['range','attribution']
    notes={'range':['bar'],'attribution':['cue']}
    path=Path(folder)
    path.mkdir()
    (path/'bar.txt').write_text('Synthetic USD observations '+repr(series))
    (path/'cue.txt').write_text('Fictional caption '+repr(cues))
    evidence=register(path,[('bar','bar.txt'),('cue','cue.txt')])
    pending=remaining(items,notes,path,evidence)
    return dict(synthetic=True,cutoff_exclusive='2026-11-23',span=[first,last],phrase=phrase,
                price=price,comparisons=comparisons,pending=pending,evidence=evidence,
                coverage=report(items,items,notes,{'range':['checked'],'attribution':['unresolved']}))
