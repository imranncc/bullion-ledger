from diagnostics.observe import observe, rejected
from markets.workbook import monthly, export
from markets.test_workbook import sample
import io, csv, re




def shifted(header):
    return [column for column,name in [('BR','gold'),('BT','silver')] if header.get(column,'').strip().lower()!=name]


observe('Check column addresses before trusting workbook labels', [shifted({'BR':'Gold','BT':' Silver '}),shifted({'BR':'silver','BT':'gold'})], [[], ['BR', 'BT']])


def gaps(rows):
    keys=[12*int(r['month'][:4])+int(r['month'][5:]) for r in rows]
    return [(rows[i]['month'],b-a-1) for i,(a,b) in enumerate(zip(keys,keys[1:])) if b-a>1]


observe('Locate missing months without filling their values', [gaps(monthly(sample(['2025M12','2026M03']))[0]),gaps(monthly(sample())[0])], [[['2025-12', 2]], []])


def roundtrip(buffer):
    rows,_=monthly(buffer)
    stream=io.StringIO()
    export(rows,stream)
    parsed=list(csv.reader(io.StringIO(stream.getvalue())))
    return parsed[0],parsed[-1]


observe('Audit the CSV header and field order after export', [roundtrip(sample())], [[['month', 'gold_usd', 'silver_usd', 'gsr'], ['2026-02', '2000.0', '25.0', '80.0']]])


def resolve(index,strings):
    if not index.isdecimal() or int(index)>=len(strings):return None
    return strings[int(index)]


observe('Flag conflicting sheet references across shared strings', [resolve('0',['a']),resolve('-1',['a']),resolve('1',['a'])], ['a', None, None])


def units(gold,silver):
    if gold!=silver:return 'mismatch'
    return 'ready' if gold==('USD','ozt') else 'convert separately'


observe('Identify monthly exports that need a units review', [units(('USD','ozt'),('USD','ozt')),units(('USD','g'),('USD','g')),units(('CAD','g'),('USD','g'))], ['ready', 'convert separately', 'mismatch'])
