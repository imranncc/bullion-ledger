"""Read trusted OOXML monthly price exports using the reviewed sheet layout."""
import csv
import math
import re
import xml.etree.ElementTree as ET
from zipfile import ZipFile

NS = '{http://schemas.openxmlformats.org/spreadsheetml/2006/main}'


def monthly(path):
    with ZipFile(path) as archive:
        strings = [''.join(si.itertext()) for si in ET.fromstring(archive.read('xl/sharedStrings.xml'))]
        def rows(sheet):
            root = ET.fromstring(archive.read(f'xl/worksheets/sheet{sheet}.xml'))
            for row in root.find(NS+'sheetData'):
                cells = {}
                for c in row:
                    raw = c.findtext(NS+'v')
                    if raw is None:
                        continue
                    key = re.sub(r'\d+', '', c.attrib['r'])
                    if key in cells:
                        raise ValueError('Duplicate column')
                    if c.get('t') == 's' and (not raw.isdecimal() or int(raw) >= len(strings)):
                        raise ValueError('Invalid shared string')
                    cells[key] = strings[int(raw)] if c.get('t') == 's' else raw
                yield cells

        metadata = [row for row in rows(4) if any('Gold' in v or 'Silver' in v for v in row.values())]
        result = []
        for cells in rows(2):
            label = cells.get('A','')
            if not re.match(r'^\d{4}M',label):
                continue
            if not re.fullmatch(r'\d{4}M(0[1-9]|1[0-2])',label):
                raise ValueError('Invalid month')
            month = label.replace('M','-')
            if result and month <= result[-1]['month']:
                raise ValueError('Months must increase')
            gold, silver = [float(cells.get(k, 'nan')) for k in ('BR','BT')]
            if not all(math.isfinite(v) and v > 0 for v in (gold,silver,gold/silver if silver else 0)):
                raise ValueError('Missing or invalid USD pair')
            result.append(dict(month=month,gold_usd=gold,silver_usd=silver,gsr=gold/silver))
        if not result:
            raise ValueError('No monthly rows')
        return result,metadata


def export(rows, stream):
    writer = csv.DictWriter(stream, fieldnames=['month','gold_usd','silver_usd','gsr'])
    writer.writeheader()
    writer.writerows(rows)
