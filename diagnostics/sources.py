from diagnostics.observe import observe, rejected
from markets.evidence import register
from pathlib import Path
from tempfile import TemporaryDirectory




def distinct(records):
    digests=[r['sha256'] for r in records.values() if r]
    return len(digests),len(set(digests)),len(records)-len(digests)


observe('Count distinct source bytes across multiple filenames', [distinct({'a':{'sha256':'x'},'b':{'sha256':'x'},'c':None})], [[2, 1, 1]])


def linked():
    with TemporaryDirectory() as tmp:
        folder=Path(tmp)/'sources';folder.mkdir()
        peer=Path(tmp)/'sample';peer.write_text('fictional')
        (folder/'alias').symlink_to(peer)
        return rejected(lambda:register(folder,[('a','alias')]))


observe('Reject linked source files outside the evidence folder', [linked()], [True])
