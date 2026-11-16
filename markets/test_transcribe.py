import unittest
from types import SimpleNamespace
from markets.transcribe import transcribe


class Audio(unittest.TestCase):
    def test_stereo(self):
        def fake(samples,**options):
            self.assertEqual(samples,[0,.5,1,1])
            self.assertFalse(options['condition_on_previous_text'])
            return [SimpleNamespace(start=65.9,text=' sample ')],None
        self.assertEqual(transcribe([[-1,1],[1,1]],8000,fake),['[01:05] sample'])
