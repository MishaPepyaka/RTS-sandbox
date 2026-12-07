import json
from pathlib import Path
import struct
import sys
import unittest

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'tools'))
from native_sprites import decode_grp, lcw, mix_hash, read_mix, xor_delta


class NativeSpriteTests(unittest.TestCase):
    def test_grp_literal_repeat_and_transparency(self):
        data = struct.pack('<HHHBBBBI', 1, 5, 1, 0, 0, 5, 1, 14)
        data += struct.pack('<H', 2) + bytes([1, 7, 66, 8, 130])
        self.assertEqual(decode_grp(data), (5, 1, [bytes([7, 8, 8, 0, 0])]))

    def test_grp_rejects_overflow(self):
        data = struct.pack('<HHHBBBBI', 1, 1, 1, 0, 0, 1, 1, 14)
        with self.assertRaises(ValueError):
            decode_grp(data + struct.pack('<H', 2) + bytes([130]))

    def test_mix_index_and_bounds(self):
        key = mix_hash('test.shp')
        header = struct.pack('<HIIII', 1, 3, key, 0, 3)
        self.assertEqual(read_mix(header + b'abc'), {key: b'abc'})
        self.assertEqual(key, mix_hash('TEST.SHP'))
        with self.assertRaises(ValueError): read_mix(header + b'ab')

    def test_lcw_literal_and_backreference(self):
        self.assertEqual(lcw(bytes([131, 1, 2, 3, 0, 3, 128]), 0, 6), bytes([1, 2, 3] * 2))
        with self.assertRaises(ValueError): lcw(bytes([131, 1, 2, 3, 128]), 0, 2)

    def test_xor_preserves_skipped_pixels(self):
        self.assertEqual(xor_delta(bytes([129, 1, 7, 128, 0, 0]), 0, bytes([1, 2, 3])), bytes([1, 5, 3]))
        with self.assertRaises(ValueError): xor_delta(bytes([132]), 0, bytes(3))

    def test_available_roster_and_frame_bounds(self):
        # Generated assets are prepared by prepare_demo.py before integration tests.
        stamp = ROOT / 'game/assets/native_stamp.json'
        if not stamp.exists(): self.skipTest('Run tools/prepare_demo.py to stage reference art')
        from PIL import Image
        data = json.loads(stamp.read_text())
        self.assertEqual(len(data['units']), 143)
        self.assertEqual({u['game'] for u in data['units'].values()}, {'starcraft', 'red_alert', 'warcraft2'})
        for kind, animations in data['animations'].items():
            with Image.open(ROOT / f'game/assets/{kind}.png') as image:
                self.assertIsNotNone(image.getbbox(), kind)
                for frames in animations.values():
                    self.assertTrue(frames, kind)
                    for x, y, width, height in frames:
                        self.assertTrue(0 <= x < x + width <= image.width, kind)
                        self.assertTrue(0 <= y < y + height <= image.height, kind)
