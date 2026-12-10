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
