"""Run with python3 -m markets.demo NEW_DIRECTORY."""
from pathlib import Path
import sys
from .bands import BANDS, crossings, ranges
from .frequency import events
from .collect import collect, audio_needed
from .index import index
from .prices import closes, align
from .workbook import monthly, export


def example(folder):
    items = {
        'clip':dict(date='20261115',creator='Studio A',title='Silver sample',captions='00:00:02.000 --> 00:00:05.000\nSilver example'),
        'waiting':dict(date='20261114',creator='Studio B',title='No evidence yet')
    }
    posts = collect(items,{},items.get)
    index(posts,folder)
    import json
    from .replay import replay
    from .reviewcase import examine
    report = dict(study=replay(),review=examine(Path(folder)/'proof'))
    (Path(folder)/'comparison.json').write_text(json.dumps(report,indent=2))
    print('Fictional comparison saved in comparison.json')
    print('Missing audio',audio_needed(posts,set()))
    rows = [dict(month='2026-01',gsr=80),dict(month='2026-04',gsr=60)]
    print('Synthetic crossings',list(crossings(rows,80,60)))
    chart = {'chart':{'result':[{'timestamp':[1794744000],'indicators':{'quote':[{'close':[100]}]}}]}}
    print('Synthetic USD observations',list(align({'GLD':closes('GLD',chart),'BTC-USD':{}})))


def workbook(source,destination):
    rows,metadata = monthly(source)
    print('Verify column units against metadata',metadata)
    with Path(destination).open('x') as stream:
        export(rows,stream)
    print('Yearly extremes',list(ranges(rows)))
    for lower,upper in [(5,15),(7.5,12.5)]:
        print("Inclusive reset study",lower,upper,list(events(rows,lower,upper)))
    for high,low in BANDS:
        print(high,low,list(crossings(rows,high,low)))


if __name__ == '__main__':
    if len(sys.argv)==2:
        example(sys.argv[1])
    elif len(sys.argv)==3:
        workbook(*sys.argv[1:])
    else:
        raise SystemExit(__doc__)
