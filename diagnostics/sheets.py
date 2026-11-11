from diagnostics.observe import observe, rejected
from markets.workbook import monthly, export
from markets.test_workbook import sample
import io, csv, re




def shifted(header):
    return [column for column,name in [('BR','gold'),('BT','silver')] if header.get(column,'').strip().lower()!=name]


observe('Check column addresses before trusting workbook labels', [shifted({'BR':'Gold','BT':' Silver '}),shifted({'BR':'silver','BT':'gold'})], [[], ['BR', 'BT']])
