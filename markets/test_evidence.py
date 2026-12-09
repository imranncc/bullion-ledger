import unittest
from markets.evidence import *


class Review(unittest.TestCase):
    def test_evidence(self):
        import tempfile
        with tempfile.TemporaryDirectory() as folder:
            p=Path(folder)/'sample.bin'
            p.write_bytes(b'%PDF-synthetic')
            items=[('a',p.name),('b',None)]
            saved=register(folder,items)
            self.assertEqual(saved['a']['kind'],'pdf')
            self.assertIsNone(saved['b'])
            p.write_bytes(b'changed')
            self.assertNotEqual(saved,register(folder,items))
            with self.assertRaises(ValueError): register(folder,[('c','../sample.bin')])
