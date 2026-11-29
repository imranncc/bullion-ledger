from bisect import bisect_right
import re


def locate(cues,phrase):
    offsets,words,times=[],[],[]
    offset=0
    for time,text in cues:
        text=' '.join(text.split())
        if not text:
            continue
        offsets.append(offset)
        words.append(text)
        times.append(time)
        offset+=len(text)+1
    joined=' '.join(words)
    if not phrase.strip():
        raise ValueError('Missing phrase')
    for hit in re.finditer(r'(?<!\w)'+re.escape(phrase)+r'(?!\w)',joined,re.I):
        first=bisect_right(offsets,hit.start())-1
        last=bisect_right(offsets,hit.end()-1)-1
        yield times[first],times[last],hit.group()
