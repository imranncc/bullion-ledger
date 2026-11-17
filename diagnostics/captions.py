from diagnostics.observe import observe, rejected
from markets.index import captions
from html import escape
import re




def cue_lines(words):
    raw='\n\n'.join(f'00:00:0{i}.000 --> 00:00:09.000\n{word}' for i,word in enumerate(words))
    return list(captions(raw))


observe('Preserve repeated speech after an intervening cue', [cue_lines(['one','one','two','one'])], [['[00:00:00] one', '[00:00:02] two', '[00:00:03] one']])
