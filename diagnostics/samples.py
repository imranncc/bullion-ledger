from diagnostics.observe import observe, rejected
from markets.transcribe import mono16,transcribe
from math import isfinite
from types import SimpleNamespace




def shape(frames):
    if not frames or not frames[0]:return False
    return all(len(row)==len(frames[0]) and all(map(isfinite,row)) for row in frames)


observe('Reject inconsistent channel widths before mixing', [shape([[1,0],[1,0]]),shape([[0],[1,0]]),shape([[float('nan')]])], [True, False, False])
