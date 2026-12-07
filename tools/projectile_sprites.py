"""Extract native weapon sprites, keeping flight and impact clips separate."""
from native_sprites import decode_grp, decode_shp, indexed_image, mix_hash
from PIL import ImageOps


def export_projectiles(sc, root, scripts, palette, ra_files, ra_palette, out, pack_frames):
    specs = {
        'sc_plasma':('unit/bullet/dragbull.grp',False),
        'sc_missile':('unit/bullet/gemini.grp',True),
        'sc_acid':('unit/bullet/spores.grp',False),
        'sc_grenade':('unit/bullet/grenade.grp',False),
        'sc_spike':('unit/bullet/spike.grp',False),
        'sc_blast':('unit/bullet/blastcan.grp',True),
    }
    result = {}
    directions = ['up','upRight','right','downRight','down','downLeft','left','upLeft']
    for key,(filename,turns) in specs.items():
        w,h,frames = decode_grp(sc.read(root+filename))
        info = scripts.by_file[filename]
        flight = scripts.timeline(info,'init')['frames']
        death = scripts.timeline(info,'death')
        impact = death['frames'] if death['played'] else []
        images, indexes = [], {}
        for action,clip in [('flight',flight),('impact',impact)]:
            for i,direction in enumerate(directions):
                indexes[action+direction] = []
                for frame in clip:
                    base = frame['frame']
                    index = base + ([0,4,8,12,16,12,8,4][i] if turns and base+16 < len(frames) else 0)
                    if not 0 <= index < len(frames): raise ValueError(f'{filename}: invalid projectile frame')
                    image = indexed_image(frames[index],w,h,palette)
                    if turns and i > 4: image = ImageOps.mirror(image)
                    indexes[action+direction].append(len(images)); images.append(image)
        rects = pack_frames(images,out/(key+'.png'))
        result[key] = {'texture':key,'scale':1.0 if key == 'sc_spike' else 0.7,'ground':key == 'sc_spike','clips':{k:[rects[i] for i in v] for k,v in indexes.items()}}
    for key,filename,directional in [('ra_shell','120mm.shp',False),('ra_missile','missile.shp',True)]:
        w,h,frames = decode_shp(ra_files[mix_hash(filename)])
        rects = pack_frames([indexed_image(f,w,h,ra_palette,shadow_index=4) for f in frames],out/(key+'.png'))
        clips = {}
        for i,direction in enumerate(directions):
            index = ((8-i)%8)*len(frames)//8 if directional else 0
            clips['flight'+direction] = [rects[index]]
            clips['impact'+direction] = []
        result[key] = {'texture':key,'scale':1.25,'clips':clips}
    return result


def weapon_for(unit, key):
    if not unit['projectile']: return ''
    role = unit['role']
    if key.startswith('ra_'):
        if role == 'flame': return 'fire'
        if key in ('ra_e1','ra_e7','ra_jeep','ra_yak','ra_hind','ra_pt','ra_spy','ra_gnrl'): return 'bullet'
        return 'ra_missile' if key in ('ra_e3','ra_v2rl','ra_mig','ra_heli','ra_ss','ra_msub') else 'ra_shell'
    if key in ('sc_marine','sc_ghost','sc_ughost','sc_goliath'): return 'bullet'
    if key == 'sc_firebat': return 'fire'
    if key in ('sc_tank','sc_stank'): return 'ra_shell'
    if key == 'sc_vulture': return 'sc_grenade'
    if key == 'sc_hydra': return 'needle'
    if key in ('sc_lurker','sc_zlurker'): return 'sc_spike'
    if unit['race'] == 'zerg': return 'sc_acid'
    if key in ('sc_phoenix','sc_bomber'): return 'sc_missile'
    if key == 'sc_battlecr': return 'sc_blast'
    return 'sc_plasma'
