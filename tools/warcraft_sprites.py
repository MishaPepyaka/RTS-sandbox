"""Read Warcraft II WAR entries and export five-facing GRPs as eight-facing clips.

Format references: war2/war2tools and Wargus wartool.cpp. No downloaded code runs.
"""
import json
import struct
from PIL import Image, ImageOps
from native_sprites import decode_grp


class WarArchive:
    def __init__(self, data):
        self.data = data
        if len(data) < 8 or struct.unpack_from('<I',data)[0] != 0x19:
            raise ValueError('Invalid WAR header')
        count = struct.unpack_from('<H',data,4)[0]
        if len(data) < 8+count*4: raise ValueError('Truncated WAR directory')
        self.offsets = struct.unpack_from('<'+'I'*count,data,8)

    def entry(self, index):
        if not 0 <= index < len(self.offsets): raise ValueError('Invalid WAR entry')
        offset = self.offsets[index]
        if offset+4 > len(self.data): raise ValueError('WAR offset outside archive')
        word = struct.unpack_from('<I',self.data,offset)[0]
        length, flags = word & 0xffffff, word >> 24
        cursor = offset+4
        if flags == 0:
            result = self.data[cursor:cursor+length]
            if len(result) != length: raise ValueError('Truncated WAR entry')
            return result
        if flags != 0x20: raise ValueError('Unsupported WAR compression')
        output, window = bytearray(), bytearray(4096)
        position = 0
        def read(count):
            nonlocal cursor
            value = self.data[cursor:cursor+count]
            if len(value) != count: raise ValueError('Truncated WAR compressed stream')
            cursor += count
            return value
        while len(output) < length:
            control = read(1)[0]
            for bit in range(8):
                if len(output) == length: break
                if control & (1 << bit):
                    value = read(1)[0]
                    output.append(value); window[position%4096] = value; position += 1
                else:
                    token = int.from_bytes(read(2),'little')
                    source, count = token & 4095, (token >> 12)+3
                    for i in range(min(count,length-len(output))):
                        value = window[(source+i)%4096]
                        output.append(value); window[position%4096] = value; position += 1
        return bytes(output)


def export_warcraft(root, out, pack_frames, stats):
    archive = WarArchive((root/'references/downloads/warcraft2/maindat.war').read_bytes())
    roster = json.loads((root/'game/data/warcraft_roster.json').read_text())
    recipes = json.loads((root/'game/data/warcraft_sequences.json').read_text())
    units, animations, durations, anchors, icons = {}, {}, {}, {}, {}
    directions = ['up','upRight','right','downRight','down','downLeft','left','upLeft']
    for entry in roster:
        key = entry['id']
        width,height,source = decode_grp(archive.entry(entry['entry']))
        palette = bytes(v*4 for v in archive.entry(entry.get('palette',2)))
        if len(palette) != 768: raise ValueError('Invalid Warcraft palette')
        recipe = recipes[entry['animation']]
        images, indices, waits = [], {}, {}
        for action, source_action in [('idle','Still'),('move','Move'),('attack','Attack'),('death','Death')]:
            clip = recipe.get(source_action, [[0,4]])
            for i,direction in enumerate(directions):
                name = direction if action == 'move' else action+direction[0].upper()+direction[1:]
                indices[name],waits[name] = [],[]
                for base,ticks in clip:
                    index = base + [0,1,2,3,4,3,2,1][i]
                    if index >= len(source): raise ValueError(f'{key}/{action}: frame {index}/{len(source)}')
                    image = Image.frombytes('P',(width,height),source[index])
                    image.putpalette(palette)
                    image.info['transparency'] = bytes(0 if v in (0,255) else 255 for v in range(256))
                    image = image.convert('RGBA')
                    if i > 4: image = ImageOps.mirror(image)
                    indices[name].append(len(images)); images.append(image)
                    waits[name].append(ticks/30.0)
        rects = pack_frames(images,out/(key+'.png'))
        animations[key] = {a:[rects[i] for i in v] for a,v in indices.items()}
        durations[key] = waits
        anchors[key] = [width*0.5,height*0.78]
        idle = images[indices['idleDown'][0]]
        bounds = idle.getbbox()
        x,y,_,_ = animations[key]['idleDown'][0]
        if not bounds: raise ValueError(f'{key}: blank idle sprite')
        left,top,right,bottom = bounds
        icons[key] = [x+left,y+top,right-left,bottom-top]
        unit = stats(entry['role'])
        unit.update(entry)
        unit.update(game='warcraft2',animation_note='wargus_sequences',source_frames=len(source),
                    scale=min(1.15,105/max(width,height)),attack_seconds=sum(waits['attackDown']),windup=max(0.05,recipe.get('windup',0.24)))
        unit.update(entry.get('stats',{}))
        unit['interval'] = max(unit['interval'],unit['attack_seconds'])
        unit['projectile'] = entry.get('projectile',unit['projectile'])
        units[key] = unit
    return units,animations,durations,anchors,icons
