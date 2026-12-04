from diagnostics.observe import observe, rejected
from markets.evidence import register
from pathlib import Path
from tempfile import TemporaryDirectory




def distinct(records):
    digests=[r['sha256'] for r in records.values() if r]
    return len(digests),len(set(digests)),len(records)-len(digests)


observe('Count distinct source bytes across multiple filenames', [distinct({'a':{'sha256':'x'},'b':{'sha256':'x'},'c':None})], [[2, 1, 1]])
