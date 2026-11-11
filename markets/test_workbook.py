import io
import unittest
from zipfile import ZipFile
from markets.workbook import monthly, export, NS


def sample(labels=('2026M01','2026M02'), silver='25'):
    buf = io.BytesIO()
    xml = lambda tag, body: f'<{tag} xmlns="{NS[1:-1]}">{body}</{tag}>'
    with ZipFile(buf, 'w') as z:
        z.writestr('xl/sharedStrings.xml',xml('sst',''.join(f'<si><t>{x}</t></si>' for x in labels)))
        rows = ''.join(f'<row><c r="A{i}" t="s"><v>{i-1}</v></c><c r="BR{i}"><v>2000</v></c><c r="BT{i}"><v>{silver}</v></c></row>' for i in range(1,len(labels)+1))
        z.writestr('xl/worksheets/sheet2.xml',xml('worksheet','<sheetData>'+rows+'</sheetData>'))
        z.writestr('xl/worksheets/sheet4.xml',xml('worksheet','<sheetData><row><c r="A1"><v>Gold USD</v></c></row></sheetData>'))
    return buf


class Workbook(unittest.TestCase):
    def test_pair(self):
        rows,meta = monthly(sample())
        self.assertEqual(meta,[{'A':'Gold USD'}])
        stream = io.StringIO()
        export(rows,stream)
        self.assertEqual(stream.getvalue().splitlines()[2],'2026-02,2000.0,25.0,80.0')

    def test_reject(self):
        for buf in (sample([]),sample(['2026M13']),sample(['2026M01']*2),sample(silver='0'),sample(silver='NaN')):
            with self.assertRaises(ValueError):
                monthly(buf)
