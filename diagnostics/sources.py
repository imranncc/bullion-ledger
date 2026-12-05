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


def availability(payload):
    if payload is None:return 'not saved'
    return 'empty' if not payload.strip() else 'inspect'


observe('Distinguish an empty saved file from missing bytes', [[availability(x) for x in [None,b'',b' ',b'example']]], [['not saved', 'empty', 'empty', 'inspect']])


def collision(keys):
    with TemporaryDirectory() as tmp:
        return rejected(lambda:register(tmp,[(k,None) for k in keys]))


observe('Identify reused source IDs before resolving links', [collision(['a','b']),collision(['a','a'])], [False, True])


def families(items):
    return len({family for family,digest in items}),len({digest for family,digest in items})


observe('Group alternate renderings of a single source', [families([('document','xml'),('document','html'),('other','pdf')])], [[2, 3]])
