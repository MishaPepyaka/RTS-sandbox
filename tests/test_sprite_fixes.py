import json
from pathlib import Path
import struct
import sys
import unittest
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'tools'))
from native_sprites import indexed_image
from starcraft_animation import Scripts
from starcraft_terrain import megatile


class SpriteFixTests(unittest.TestCase):
    def test_shadow_uses_index_not_rgb_key(self):
        palette = bytearray(768)
        palette[12:15] = palette[15:18] = bytes([0,255,0])
        image = indexed_image(bytes([0,4,5]),3,1,bytes(palette),shadow_index=4)
        self.assertEqual(image.getpixel((0,0))[3],0)
        self.assertEqual(image.getpixel((1,0)),(0,0,0,110))
        self.assertEqual(image.getpixel((2,0)),(0,255,0,255))

    def test_terrain_minitile_flip_and_opaque_zero(self):
        palette = bytes(range(256))*3
        vr4 = bytes([0,1,2,3,4,5,6,7])*8
        image = megatile(struct.pack('<16H',1,*([0]*15)),vr4,palette,0)
        self.assertEqual(image.getpixel((0,0))[:3],tuple(palette[21:24]))
        self.assertEqual(image.getpixel((7,0))[3],255)
        with self.assertRaises(ValueError): megatile(bytes(32),b'',palette,0)

class ReferenceSpriteTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        if not (ROOT / "game/assets/native_stamp.json").exists():
            raise unittest.SkipTest("Run tools/prepare_demo.py to stage reference art")
        cls.stamp = json.loads((ROOT/'game/assets/native_stamp.json').read_text())
        cls.scripts = Scripts(ROOT/'references/downloads/starcraft')

    def test_marine_walk_and_attack_are_separate_original_banks(self):
        info = self.scripts.by_file['unit/terran/marine.grp']
        walk = self.scripts.timeline(info,'move')['frames']
        attack = self.scripts.timeline(info,'attack')['frames']
        self.assertIn(85,[f['frame'] for f in walk])
        self.assertIn(204,[f['frame'] for f in walk])
        self.assertIn(17,[f['frame'] for f in attack])
        self.assertNotIn(221,[f['frame'] for f in walk])
        self.assertLess(sum(f['ticks'] for f in attack),64)

    def test_all_starcraft_units_have_timed_states(self):
        units = {k:v for k,v in self.stamp['units'].items() if k.startswith('sc_')}
        self.assertEqual(len(units),58)
        for key, unit in units.items():
            self.assertEqual(unit['animation_note'],'iscript',key)
            for state in ('up','right','idleDown','attackRight','deathDown'):
                frames = self.stamp['animations'][key][state]
                waits = self.stamp['durations'][key][state]
                self.assertEqual(len(frames),len(waits),key)
                self.assertTrue(all(t>0 for t in waits),key)

    def test_walking_infantry_exports_different_visible_frames(self):
        for key in ('sc_marine','sc_ghost','sc_zergling','sc_hydra','sc_dragoon','sc_zealot','sc_zlurker'):
            with Image.open(ROOT/f'game/assets/{key}.png') as image:
                pixels = set()
                for x,y,w,h in self.stamp['animations'][key]['right']:
                    pixels.add(image.crop((x,y,x+w,y+h)).tobytes())
                self.assertGreater(len(pixels),2,key)

    def test_death_does_not_rotate_through_other_frames(self):
        anim = self.stamp['animations']['sc_marine']
        with Image.open(ROOT/'game/assets/sc_marine.png') as image:
            def pixels(rect):
                x,y,w,h=rect
                return image.crop((x,y,x+w,y+h)).tobytes()
            self.assertEqual(pixels(anim['deathUp'][0]),pixels(anim['deathRight'][0]))

    def test_red_alert_shadow_export_is_translucent_black(self):
        with Image.open(ROOT/'game/assets/ra_e1.png') as image:
            colors = set(struct.iter_unpack('4B', image.tobytes()))
            self.assertIn((0,0,0,110),colors)
            self.assertNotIn((0,252,0,255),colors)

    def test_native_weapons_and_terrain_are_staged(self):
        self.assertEqual(self.stamp['units']['sc_marine']['projectile'],'bullet')
        self.assertEqual(self.stamp['units']['sc_dragoon']['projectile'],'sc_plasma')
        self.assertEqual(self.stamp['units']['ra_1tnk']['projectile'],'ra_shell')
        self.assertEqual(self.stamp['units']['ra_v2rl']['projectile'],'ra_missile')
        for key, effect in self.stamp['projectiles'].items():
            with Image.open(ROOT/f'game/assets/{key}.png') as image:
                for name, frames in effect['clips'].items():
                    if name.startswith('flight'): self.assertTrue(frames,key)
                    for x,y,w,h in frames:
                        self.assertTrue(0 <= x < x+w <= image.width,key)
                        self.assertTrue(0 <= y < y+h <= image.height,key)
        with Image.open(ROOT/'game/assets/sc_badlands.png') as image:
            self.assertEqual(image.getextrema()[3],(255,255))

    def test_native_anchors_stay_independent_of_overlay_padding(self):
        import zipfile
        from native_sprites import decode_grp
        with zipfile.ZipFile(ROOT/'references/downloads/starcraft/bwmapgfx.zip') as archive:
            base = archive.namelist()[0].split('/')[0]+'/resources/'
            for kind in ('sc_firebat','sc_marine','sc_ultra'):
                unit = self.stamp['units'][kind]
                _, height, _ = decode_grp(archive.read(base+unit['file']))
                _,_,w,h = self.stamp['animations'][kind]['idleDown'][0]
                anchor = self.stamp['anchors'][kind]
                self.assertEqual(anchor[0],w/2)
                self.assertAlmostEqual(anchor[1]-h/2,height*0.28)
                _,_,iw,ih = self.stamp['icons'][kind]
                self.assertLessEqual(iw,w)
                self.assertLess(ih,h)

    def test_separate_death_sprite_is_resolved(self):
        info = self.scripts.by_file['unit/zerg/overlord.grp']
        overlays = self.scripts.timeline(info,'death')['overlays']
        self.assertIn('unit/zerg/zovdeath.grp',[self.scripts.images[i]['file'] for i in overlays])
