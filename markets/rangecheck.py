import re
from .sessions import context


def inspect_price(series,day,token):
    match=re.fullmatch(r'\$?(\d{1,3}(?:,\d{3})+|\d+)(?:\.(\d+))?([kK]?)',token.strip())
    if not match:
        return 'unparsed'
    value=float(match[1].replace(',','')+'.'+(match[2] or '0'))*(1000 if match[3] else 1)
    observed=context(series,day)
    if not observed or not observed['exact']:
        return 'missing session'
    low,high,close=observed['bar']
    if not .65*close < value < 1.35*close:
        return 'manual outlier'
    return 'inside range' if low<=value<=high else 'outside range'
