import tempfile
import unittest
from pathlib import Path
from markets.index import index


class Index(unittest.TestCase):
    def test_provenance(self):
        item = dict(date='20261208',creator='<sample>',title='Gold <tag>')
        text = 'WEBVTT\n\n00:00:01.000 --> 00:00:02.000\n<b>Silver</b>\nSilver'
        with tempfile.TemporaryDirectory() as d:
            path = Path(d)/'result'
            rows = index({'a':dict(item,captions=text,asr=['ignore']),'b':dict(item,captions='WEBVTT',asr=['other']),'c':item},path)
            self.assertEqual([(r['method'],r['metals']) for r in rows],[('Captions',True),('Local ASR',False),('Pending',False)])
            self.assertEqual((path/'a.txt').read_text().count('Silver'),1)
            self.assertNotIn('<tag>',(path/'index.html').read_text())
            self.assertFalse((path/'c.txt').exists())
            with self.assertRaises(FileExistsError):
                index({},path)
