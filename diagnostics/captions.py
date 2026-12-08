from diagnostics.observe import observe, rejected
from markets.index import captions
from html import escape
import re




def cue_lines(words):
    raw='\n\n'.join(f'00:00:0{i}.000 --> 00:00:09.000\n{word}' for i,word in enumerate(words))
    return list(captions(raw))


observe('Preserve repeated speech after an intervening cue', [cue_lines(['one','one','two','one'])], [['[00:00:00] one', '[00:00:02] two', '[00:00:03] one']])


def method(text,asr):
    if list(captions(text)):return 'captions'
    return 'local' if any(s.strip() for s in asr) else 'pending'


observe('Distinguish empty caption tracks from usable speech', [method('WEBVTT',[' ']),method('WEBVTT',['cue']),method('00:01.000 --> 00:02.000\ntext',['alt'])], ['pending', 'local', 'captions'])


def terms(lines):
    return sorted(set(re.findall(r'\b(?:gold|silver|bullion)\b',' '.join(lines).lower())))


observe('Report transcript terms without matching embedded words', [terms(['Gold GOLD','silverware','Bullion']),terms(['golden'])], [['bullion', 'gold'], []])


def preview(text):
    return [escape(line) for line in captions('00:01.000 --> 00:02.000\n'+text)]


observe('Prevent caption entities from becoming page markup', [preview('&lt;tag&gt; &amp; <b>sample</b>')], [['[00:01] &lt;tag&gt; &amp; sample']])
