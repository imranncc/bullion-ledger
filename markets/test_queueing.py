import unittest
from markets.queueing import *


class Review(unittest.TestCase):
    def test_queueing(self):
        import tempfile
        from pathlib import Path
        with tempfile.TemporaryDirectory() as folder:
            p=Path(folder)/'note.txt'
            p.write_text('fictional')
            pinned=register(folder,[('example','note.txt'),('missing',None)])
            run=lambda notes:remaining(['a','b'],notes,folder,pinned)
            self.assertEqual(run({'b':['example']}),['a'])
            for reviews in [{'x':['example']},{'a':['missing']}]:
                with self.assertRaises(ValueError): run(reviews)
            p.write_text('revised')
            with self.assertRaises(ValueError): run({'a':['example']})
