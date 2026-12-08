from diagnostics.observe import observe, rejected
from markets.transcribe import mono16,transcribe
from math import isfinite
from types import SimpleNamespace




def shape(frames):
    if not frames or not frames[0]:return False
    return all(len(row)==len(frames[0]) and all(map(isfinite,row)) for row in frames)


observe('Reject inconsistent channel widths before mixing', [shape([[1,0],[1,0]]),shape([[0],[1,0]]),shape([[float('nan')]])], [True, False, False])


def cancelled(frames):
    peak=max(abs(v) for row in frames for v in row)
    return peak>0 and max(map(abs,mono16(frames,16000)))<peak*.01


observe('Detect cancellation when a stereo mix becomes silent', [cancelled([[1,-1]]),cancelled([[0,0]]),cancelled([[.25,.25]])], [True, False, False])


def lengths(size,rate):
    result=list(mono16([[1.0]]*size,rate))
    return len(result),0<=len(result)*rate-size*16000<rate


observe('Bound duration drift for nonintegral resampling ratios', [lengths(441,44100),lengths(442,44100),lengths(1,8000)], [[160, True], [161, True], [2, True]])


def invalid_start(starts):
    last=0
    for i,t in enumerate(starts,1):
        if not isfinite(t) or t<last:return i
        last=t
    return None


observe('Validate segment order before rendering timestamps', [invalid_start([0,60,65]),invalid_start([4,3]),invalid_start([-1])], [None, 2, 1])
