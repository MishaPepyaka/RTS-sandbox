import json
from pathlib import Path
import struct
import sys
import unittest
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/'tools'))
from warcraft_sprites import WarArchive


def archive(payload):
    return struct.pack('<IHHI',0x19,1,1000,12)+payload


class WarArchiveTests(unittest.TestCase):
    def test_stored_entry(self):
        self.assertEqual(WarArchive(archive(struct.pack('<I',3)+b'abc')).entry(0),b'abc')

    def test_lz_literals_and_overlapping_dictionary_copy(self):
        data = archive(struct.pack('<I',0x20000006)+bytes([3])+b'AB'+struct.pack('<H',0x1000))
        self.assertEqual(WarArchive(data).entry(0),b'ABABAB')

    def test_bad_headers_and_truncated_entries(self):
        for data in (b'',bytes(8),struct.pack('<IHH',0x19,5,1000)):
            with self.assertRaises(ValueError): WarArchive(data)
        for payload in (struct.pack('<I',4)+b'ab',struct.pack('<I',0x20000003)+b'\x01',struct.pack('<I',0x80000001)):
            with self.assertRaises(ValueError): WarArchive(archive(payload)).entry(0)


class WarcraftReferenceTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        if not (ROOT/'game/assets/native_stamp.json').exists():
            raise unittest.SkipTest('Stage local references with tools/prepare_demo.py')
        cls.stamp = json.loads((ROOT/'game/assets/native_stamp.json').read_text())
        cls.roster = json.loads((ROOT/'game/data/warcraft_roster.json').read_text())

    def test_all_new_variants_and_shared_art_are_explicit(self):
        units = {k:v for k,v in self.stamp['units'].items() if v['game']=='warcraft2'}
        self.assertEqual(len(units),32)
        self.assertEqual(len({v['entry'] for v in units.values()}),30)
        # Ranger and berserker reuse two of the original six units' graphics.
        self.assertEqual(sum('shared_art' in u for u in units.values()),4)
        for kind in ('wc_peasant','wc_peon','wc_knight','wc_ogre','wc_mage','wc_death_knight','wc_ballista','wc_catapult','wc_battleship','wc_zeppelin'):
            self.assertIn(kind,units)
        for unit in units.values():
            self.assertTrue(unit['name_en'] and unit['name_ru'])
            self.assertEqual(unit['animation_note'],'wargus_sequences')

    def test_walking_and_attack_art_varies(self):
        for key in ('wc_peasant','wc_knight','wc_ogre','wc_mage','wc_skeleton'):
            with Image.open(ROOT/f'game/assets/{key}.png') as image:
                def pixels(action):
                    return {image.crop((x,y,x+w,y+h)).tobytes() for x,y,w,h in self.stamp['animations'][key][action]}
                self.assertGreater(len(pixels('right')),2,key)
                self.assertGreater(len(pixels('attackRight')),2,key)
                self.assertNotEqual(pixels('right'),pixels('attackRight'),key)

    def test_left_facing_mirrors_right(self):
        with Image.open(ROOT/'game/assets/wc_knight.png') as image:
            def frame(action):
                x,y,w,h=self.stamp['animations']['wc_knight'][action][0]
                return image.crop((x,y,x+w,y+h))
            self.assertEqual(frame('right').transpose(Image.Transpose.FLIP_LEFT_RIGHT).tobytes(),frame('left').tobytes())

    def test_metadata_regenerates_without_executing_lua(self):
        from extract_warcraft_sequences import extract
        self.assertEqual(extract(),json.loads((ROOT/'game/data/warcraft_sequences.json').read_text()))

    def test_support_units_do_not_gain_weapons(self):
        for kind in ('wc_zeppelin','wc_flying_machine','wc_eye','wc_human_transport','wc_orc_tanker','wc_sheep'):
            unit=self.stamp['units'][kind]
            self.assertEqual(unit['damage'],0,kind)
            self.assertEqual(unit['projectile'],'',kind)
        self.assertTrue(self.stamp['units']['wc_zeppelin']['air'])
        self.assertFalse(self.stamp['units']['wc_battleship']['anti_air'])
