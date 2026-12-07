"""Read visual frame timelines from classic IScript; never execute game code.

Binary layout references: PyMS IScriptBIN, ImagesDAT and CodeCommands.
Random branches use the main path; simulation, audio and orders are ignored.
"""
import struct
from pathlib import Path

COUNTS = {0:2,1:2,2:4,12:14,13:14,14:16,15:16,20:22,21:22,23:24,24:26,26:28,27:28,28:28,29:28}
# Operand byte counts, excluding opcode. Sound lists (25,28) have variable size.
SIZES = [2,2,1,1,2,1,2,2,4,4,2,2,0,4,4,4,4,4,2,4,4,3,0,1,2,-1,4,0,-1,0,3,1,1,0,1,1,1,1,0,0,1,1,0,1,1,0,0,0,0,1,0,0,1,2,0,2,1,2,4,6,6,2,0,2,2,1,4,0,0]


def u16(data, offset):
    return struct.unpack_from('<H', data, offset)[0]


class Scripts:
    def __init__(self, directory):
        directory = Path(directory)
        self.code = (directory / 'iscript.bin').read_bytes()
        self.sprite_images = struct.unpack_from('<517H', (directory / 'sprites.dat').read_bytes())
        dat = (directory / 'images.dat').read_bytes()
        tbl = (directory / 'images.tbl').read_bytes()
        strings = [tbl[o:tbl.index(b'\0', o)].decode('latin1').replace('\\', '/').lower()
                   for o in struct.unpack_from('<' + 'H' * u16(tbl, 0), tbl, 2)]
        self.images = []
        self.by_file = {}
        for i in range(999):
            name = strings[struct.unpack_from('<I', dat, i*4)[0]-1]
            info = {'file': 'unit/' + name, 'turns': bool(dat[999*4+i]),
                    'script': struct.unpack_from('<I', dat, 999*10+i*4)[0],
                    'draw': dat[999*8+i], 'remap': dat[999*9+i]}
            self.images.append(info)
            if info['draw'] != 10: self.by_file.setdefault(info['file'], info)
        self.headers = {}
        offset = struct.unpack_from('<I', self.code)[0]
        while u16(self.code, offset) != 65535:
            ident, head = struct.unpack_from('<HH', self.code, offset)
            if self.code[head:head+4] != b'SCPE': raise ValueError('Invalid IScript header')
            count = COUNTS[u16(self.code, head+4)]
            self.headers[ident] = list(struct.unpack_from('<' + 'H'*count, self.code, head+8))
            offset += 4

    def timeline(self, info, action):
        entries = self.headers[info['script']]
        if action == 'attack' and not any(entries[i] for i in (2,3,5,7) if i < len(entries)):
            return self.timeline(info, 'idle')
        choices = {'init':[0], 'idle':[12,0], 'move':[11,0], 'attack':[2,3,5,7,0], 'death':[1]}[action]
        pc = next((entries[i] for i in choices if i < len(entries) and entries[i]), 0)
        frames, stack, seen, overlays = [], [], {}, []
        played = False
        current, x, y = 0, 0, 0
        for _ in range(4096):
            state = (pc, tuple(stack))
            if not pc: break
            if state in seen:
                if action in ("idle", "move", "init") and frames[seen[state]:]: frames = frames[seen[state]:]
                break
            seen[state] = len(frames)
            if pc >= len(self.code): raise ValueError('IScript offset outside file')
            op = self.code[pc]
            if op >= len(SIZES): raise ValueError(f'Unknown IScript opcode {op}')
            n = SIZES[op]
            if n < 0: n = 1 + self.code[pc+1]*2
            args = self.code[pc+1:pc+1+n]
            if len(args) != n: raise ValueError('Truncated IScript instruction')
            pc += n + 1
            if op in (0,1): current = u16(args, 0); played = True
            elif op == 2: x = int.from_bytes(args, 'little', signed=True)
            elif op == 3: y = int.from_bytes(args, 'little', signed=True)
            elif op == 4: x,y = struct.unpack('bb', args)
            elif op in (5,6):
                ticks = max(1, args[0] if op == 5 else sum(args)//2)
                if ticks >= 64 and action in ('attack','death'): break
                frames.append({'frame':current,'ticks':ticks,'offset':[x,y]})
            elif op == 7: pc = u16(args, 0)
            elif op == 53: stack.append(pc); pc = u16(args, 0)
            elif op == 54:
                if not stack: break
                pc = stack.pop()
            elif op in (8,9,10,13,14): overlays.append(u16(args,0))
            elif op in (15,16,17,19,20,21,66): overlays.append(self.sprite_images[u16(args,0)])
            elif op == 29: return {'frames':[], 'overlays':overlays, 'follow':True, 'played':played}
            elif op in (22,48) or (op == 42 and action == "attack"): break
            elif op == 43: current = args[0]
            elif op == 44: current = args[0]*17
        return {'frames':frames or [{'frame':current,'ticks':4,'offset':[x,y]}], 'overlays':overlays, 'follow':False, 'played':played}


def export_unit(scripts, archive, root, filename, palette, destination, pack_frames):
    """Bake eight facings and weighted IScript clips, including death overlays."""
    from PIL import Image, ImageOps
    from native_sprites import decode_grp, indexed_image
    info = scripts.by_file[filename]
    # The first lurker entry is the egg; use the mobile unit's image entry.
    if filename.endswith('/zlurker.grp'):
        info = next(i for i in scripts.images if i['file'] == filename and i['turns'])
    cache = {}
    def resource(item):
        if item['file'] not in cache: cache[item['file']] = decode_grp(archive.read(root + item['file']))
        return cache[item['file']]
    width,height,source = resource(info)
    clips = {a:scripts.timeline(info,a) for a in ('idle','move','attack','death')}
    turret_file = {'tank':'tankt','stank':'stankt','goliath':'goliatht','wessel':'wesselt'}.get(Path(filename).stem)
    turret = scripts.by_file.get('unit/terran/'+turret_file+'.grp') if turret_file else None
    # Engine and aura overlays are declared by Init, independently of body frames.
    init = scripts.timeline(info,'init')
    layers = []
    for ident in init['overlays']:
        layer = scripts.images[ident]
        if layer['draw'] == 10 or layer['file'] == filename or layer == turret: continue
        if root + layer['file'] in archive.namelist(): layers.append(layer)
    death_layers = [scripts.images[i] for i in clips['death']['overlays']
                    if scripts.images[i]['draw'] != 10 and root + scripts.images[i]['file'] in archive.namelist()]
    death_info = death_layers[0] if death_layers else info
    if death_info != info: clips['death'] = scripts.timeline(death_info,'init')
    attack_layers = []
    for parent in [info] + ([turret] if turret else []):
        for ident in scripts.timeline(parent,'attack')['overlays']:
            layer = scripts.images[ident]
            if layer['draw'] != 10 and layer['file'] != filename and root+layer['file'] in archive.namelist():
                attack_layers.append(layer)
    all_layers = [info,death_info,*layers,*attack_layers] + ([turret] if turret else [])
    canvas_w = max(resource(layer)[0] for layer in all_layers) + 16
    canvas_h = max(resource(layer)[1] for layer in all_layers) + 16
    images, indexes, durations = [], {}, {}
    facings = [0,4,8,12,16,12,8,4]
    directions = ['up','upRight','right','downRight','down','downLeft','left','upLeft']
    def at_time(timeline, tick):
        frames = timeline['frames']
        if not frames: return {'frame':0,'ticks':1,'offset':[0,0]}
        tick %= sum(f['ticks'] for f in frames)
        for frame in frames:
            if tick < frame['ticks']: return frame
            tick -= frame['ticks']
        return frames[-1]
    def render(layer, frame, direction, death=False):
        w,h,frames = resource(layer)
        base = frame['frame']
        # Non-directional death strips are appended after 17-facing banks.
        turns = layer['turns'] and (not death or base % 17 == 0 and base+16 < len(frames))
        index = base + (facings[direction] if turns else 0)
        if not 0 <= index < len(frames): raise ValueError(f'{layer["file"]}: frame {index}/{len(frames)}')
        image = indexed_image(frames[index],w,h,palette)
        if turns and direction > 4: image = ImageOps.mirror(image)
        return image
    for action,clip in clips.items():
        base_info = death_info if action == 'death' else info
        action_layers = [] if action == 'death' else layers + ([turret] if turret else []) + (attack_layers if action == 'attack' else [])
        layer_clips = [(layer,scripts.timeline(layer, action if layer == turret else 'init')) for layer in action_layers]
        body = clip['frames']
        # Sample at every visual boundary, preserving waits and animated overlays.
        periods = [sum(f['ticks'] for f in c['frames']) for c in [clip,*[c for _,c in layer_clips]]
                   if len({(f['frame'],tuple(f['offset'])) for f in c['frames']}) > 1]
        duration = max(periods, default=4)
        duration = min(max(duration,1), 240)
        boundaries = {0,duration}
        for timeline in [clip,*[c for _,c in layer_clips]]:
            total = sum(f['ticks'] for f in timeline['frames'])
            if not total: continue
            for start in range(0,duration,total):
                for frame in timeline['frames']:
                    boundaries.add(min(start,duration)); start += frame['ticks']
        times = sorted(boundaries)
        for direction,name in enumerate(directions):
            key = name if action == 'move' else action + name[0].upper()+name[1:]
            indexes[key],durations[key] = [],[]
            for tick,end in zip(times,times[1:]):
                image = Image.new('RGBA',(canvas_w,canvas_h))
                body_frame = at_time(clip,tick)
                for layer,frame in [(base_info,body_frame)]+[(layer,body_frame if c['follow'] else at_time(c,tick)) for layer,c in layer_clips]:
                    part = render(layer,frame,direction,action == 'death')
                    x,y = frame['offset']
                    image.alpha_composite(part,((canvas_w-part.width)//2+x,(canvas_h-part.height)//2+y))
                indexes[key].append(len(images)); images.append(image)
                durations[key].append((end-tick)/24.0)
    rects = pack_frames(images,destination)
    return {k:[rects[i] for i in v] for k,v in indexes.items()},durations,len(source),min(1.1,105/max(width,height)),[canvas_w/2,canvas_h/2+height*0.28]
