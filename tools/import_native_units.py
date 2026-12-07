"""Extract unit art from downloaded Warcraft II, StarCraft and Red Alert archives.

Requires Pillow and PyCryptodome (already present in the development environment).
Output stats are sandbox presets, not a recreation of the original game rules.
"""
import hashlib
import json
import math
from pathlib import Path
import zipfile
from PIL import Image, ImageOps
from warcraft_sprites import export_warcraft
from starcraft_terrain import export_terrain
from projectile_sprites import export_projectiles, weapon_for
from starcraft_animation import Scripts, export_unit
from native_sprites import decode_grp, decode_shp, indexed_image, mix_hash, read_mix

ROOT = Path(__file__).resolve().parents[1]
DIRECTIONS = ['up', 'upRight', 'right', 'downRight', 'down', 'downLeft', 'left', 'upLeft']


def stats(role):
    air = role in ('air', 'heavy_air', 'air_support')
    support = 'support' in role
    melee = role in ('melee', 'heavy_melee', 'worker', 'mine')
    heavy = role in ('tank', 'siege', 'heavy_air', 'heavy_melee', 'naval')
    return dict(hp=280 if heavy else 100, speed=105 if air else (0 if role in ('static_support', 'mine') else 75),
                damage=0 if support else (30 if heavy else 14), armor=2 if heavy else 0,
                reach=38 if melee else (340 if role == 'siege' else 210), interval=1.5 if heavy else 1.0,
                projectile='' if melee or support else ('fire' if role in ('flame', 'siege') else 'frost'),
                air=air, anti_air=not melee, splash=45 if role in ('siege', 'flame') else 0,
                scale=1.0, role=role)


def pack_frames(images, destination):
    width, height = images[0].size
    columns = min(16, len(images))
    atlas = Image.new('RGBA', (columns * width, math.ceil(len(images)/columns) * height))
    for index, image in enumerate(images): atlas.paste(image, (index % columns * width, index // columns * height))
    atlas.save(destination)
    return [[i % columns * width, i // columns * height, width, height] for i in range(len(images))]


def build(force=False):
    source = ROOT / 'references/downloads'
    archives = [source / 'starcraft/bwmapgfx.zip', source / 'red-alert/ra-quickinstall.zip']
    inputs = [*archives, Path(__file__), ROOT / 'tools/native_sprites.py', ROOT / 'game/data/native_roster.json', ROOT / 'game/data/ra_sequences.json', ROOT / 'tools/starcraft_animation.py', ROOT / 'tools/warcraft_sprites.py', ROOT / 'game/data/warcraft_roster.json', ROOT / 'game/data/warcraft_sequences.json', source / 'warcraft2/maindat.war', ROOT / 'tools/starcraft_terrain.py', ROOT / 'tools/projectile_sprites.py', *[source / 'starcraft' / n for n in ('iscript.bin','images.dat','images.tbl','sprites.dat')]]
    signature = hashlib.sha256(b''.join(hashlib.sha256(p.read_bytes()).digest() for p in inputs)).hexdigest()
    out = ROOT / 'game/assets'
    stamp = out / 'native_stamp.json'
    if not force and stamp.exists():
        cached = json.loads(stamp.read_text())
        if cached.get('signature') == signature and all((out / (name+'.png')).exists() for name in [*cached['units'], *cached.get('projectiles', {}), 'sc_badlands']): return cached
    wanted = json.loads((ROOT / 'game/data/native_roster.json').read_text())
    sequences = json.loads((ROOT / 'game/data/ra_sequences.json').read_text())
    sc = zipfile.ZipFile(archives[0])
    sc_root = sc.namelist()[0].split('/')[0] + '/resources/'
    wpe = sc.read(sc_root + 'tileset/badlands.wpe')
    sc_palette = bytes(value for i,value in enumerate(wpe) if i % 4 != 3)
    ra = zipfile.ZipFile(archives[1])
    ra_files = {}
    for name in ra.namelist():
        if name.endswith('.mix'): ra_files.update(read_mix(ra.read(name)))
    ra_palette = bytes(min(255, value * 4) for value in ra_files[mix_hash('temperat.pal')])
    scripts = Scripts(source / "starcraft")
    durations = {}
    anchors = {}
    icons = {}
    catalog, animations, unavailable = {}, {}, []
    for entry in wanted:
        filename = entry['file']
        key = ('sc_' if entry['game'] == 'starcraft' else 'ra_') + Path(filename).stem
        unit = stats(entry['role'])
        unit.update(entry)
        try:
            if entry['game'] == 'starcraft':
                anim, timing, frame_count, scale, anchor = export_unit(scripts, sc, sc_root, filename, sc_palette, out / (key+'.png'), pack_frames)
                durations[key] = timing
                anchors[key] = anchor
                unit['animation_note'] = 'iscript'
                if key == 'sc_stank': unit['speed'] = 0
                unit['scale'] = scale
                unit['attack_seconds'] = sum(timing['attackDown'])
                frames = range(frame_count)

            else:
                name = Path(filename).stem
                seq = sequences.get(name, {})
                actual = seq.get('file', filename)
                raw = ra_files.get(mix_hash(actual))
                if raw is None and actual != filename:
                    actual = filename
                    raw = ra_files.get(mix_hash(actual))
                if raw is None: raise KeyError(actual)
                width,height,frames = decode_shp(raw)
                palette = ra_palette
                facings = int(seq.get('facings', 32))
                images = []
                anim_indices = {}
                def append_frame(index):
                    if not 0 <= index < len(frames): raise ValueError(f'{actual}: frame {index} >= {len(frames)}')
                    image = indexed_image(frames[index],width,height,palette,shadow_index=4)
                    turret_start=seq.get('turret')
                    if turret_start is not None and index < facings and turret_start+index < len(frames):
                        image.alpha_composite(indexed_image(frames[turret_start+index],width,height,palette,shadow_index=4))
                    images.append(image)
                    return len(images)-1
                for i,direction in enumerate(DIRECTIONS):
                    # Westwood facings advance counter-clockwise from north.
                    facing = ((8-i)%8) * facings // 8
                    walk=seq.get('run')
                    if walk:
                        start,length=walk
                        anim_indices[direction]=[append_frame(start + ((8-i)%8)*length+j) for j in range(length)]
                    else:anim_indices[direction]=[append_frame(min(facing,len(frames)-1))]
                    attack=seq.get('shoot')
                    key_attack='attack'+direction[0].upper()+direction[1:]
                    if attack:
                        start,length=attack
                        anim_indices[key_attack]=[append_frame(start+((8-i)%8)*length+j) for j in range(length)]
                    else:anim_indices[key_attack]=anim_indices[direction][:1]
                death=seq.get('die1')
                dead=[append_frame(death[0]+j) for j in range(death[1])] if death else anim_indices['down'][:1]
                anim_indices['deathUp']=dead
                anim_indices['deathDown']=dead
                rects=pack_frames(images,out/(key+'.png'))
                anim={action:[rects[i] for i in indexes] for action,indexes in anim_indices.items()}
                unit['animation_note']='full' if seq.get('shoot') else 'directional_only'
                unit['scale']=1.7 if width < 40 else min(1.6,95/max(width,height))
            unit['projectile'] = weapon_for(unit, key)
            unit['source_frames']=len(frames)
            icon_rect = anim.get('idleDown', anim['down'])[0]
            ix,iy,iw,ih = icon_rect
            with Image.open(out / (key+'.png')) as atlas:
                bounds = atlas.crop((ix,iy,ix+iw,iy+ih)).getbbox()
            if bounds:
                left,top,right,bottom = bounds
                icons[key] = [ix+left,iy+top,right-left,bottom-top]
            else: icons[key] = icon_rect
            catalog[key]=unit
            animations[key]=anim
        except (KeyError, ValueError, struct_error()) as error:
            unavailable.append({'unit':entry['name_en'],'file':filename,'reason':str(error)})
    wc_units, wc_animations, wc_durations, wc_anchors, wc_icons = export_warcraft(ROOT, out, pack_frames, stats)
    catalog.update(wc_units)
    animations.update(wc_animations)
    durations.update(wc_durations)
    anchors.update(wc_anchors)
    icons.update(wc_icons)
    terrain = export_terrain(sc, sc_root, out / 'sc_badlands.png', pack_frames)
    projectiles = export_projectiles(sc, sc_root, scripts, sc_palette, ra_files, ra_palette, out, pack_frames)
    result={'terrain':terrain, 'projectiles':projectiles, 'signature':signature,'units':catalog,'animations':animations,'durations':durations,'anchors':anchors,'icons':icons,'unavailable':unavailable}
    stamp.write_text(json.dumps(result,ensure_ascii=False,separators=(',',':'))+'\n')
    (ROOT/'game/data/native_import_report.json').write_text(json.dumps({'imported':list(catalog),'unavailable':unavailable},indent=2)+'\n')
    print(f'Native sprites: {len(catalog)} units imported; {len(unavailable)} unavailable.')
    for row in unavailable: print('Unavailable:',row)
    return result


def struct_error():
    import struct
    return struct.error


if __name__ == '__main__': build(force=True)
