import unittest
from markets.collect import collect, audio_needed


class Collection(unittest.TestCase):
    def test_exact(self):
        calls = []
        posts = collect(['ab','abc','ab','d'],{'abc':{},'d':{}},lambda k:calls.append(k) or {'captions':'cue'})
        self.assertEqual(calls,['ab'])
        self.assertEqual(audio_needed(posts,{'d'}),['abc'])
        with self.assertRaises(ValueError):
            collect(['../x'],{},lambda k:None)
