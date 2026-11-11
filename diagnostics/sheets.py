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
