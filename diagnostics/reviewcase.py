from diagnostics.observe import observe, rejected
from markets.reviewcase import examine
from tempfile import TemporaryDirectory
from pathlib import Path
from markets.evidence import register

def demo():
    with TemporaryDirectory() as tmp:
        return examine(Path(tmp)/'proof')


def resolved():
    with TemporaryDirectory() as tmp:
        folder=Path(tmp)/'proof';data=examine(folder)
        pairs=[(k,item['name']) for k,item in data['evidence'].items()]
        return register(folder,pairs)==data['evidence'],len(pairs)


observe('Verify that every generated cue reference resolves locally', [resolved()], [[True, 2]])


def ordered(record,cutoff):
    return record['upload']<record['start']<record['end']<cutoff


observe('Keep comparison endpoints strictly before the cutoff', [ordered(demo()['comparisons'][0],'2026-11-23'),ordered(demo()['comparisons'][0],'2026-11-20')], [True, False])


def status(record):
    return record['price'],len(record['pending']),record['coverage']['open_claims']


observe('Report unresolved attribution beside an in-range number', [status(demo())], [['inside range', 0, 1]])


def repeat():
    first=demo();second=demo()
    return first['evidence']==second['evidence'] and first['comparisons']==second['comparisons']


observe('Check deterministic evidence bytes across disposable folders', [repeat()], [True])
