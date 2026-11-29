from diagnostics.observe import observe, rejected
from markets.cues import locate




def spans(cues,phrases):
    out={}
    for phrase in phrases:
        for a,b,text in locate(cues,phrase):out.setdefault((a,b),set()).add(text.lower())
    return [sorted(g) for g in out.values()]


observe('Count overlapping phrases only once per source span', [spans([('01','gold price')],['price','gold','GOLD'])], [[['gold', 'price']]])


def reason(text,speaker):
    if not speaker:return 'unattributed'
    return 'question' if '?' in text else 'inspect'


observe('Distinguish quoted terms from a speaker attribution', [reason('Gold?',True),reason('gold',False),reason('gold',True)], ['question', 'unattributed', 'inspect'])
