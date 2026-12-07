"""Readers for classic GRP and Westwood MIX/SHP reference assets.

Format references: OpenRA's ShpTDLoader, LCWCompression, XORDeltaCompression,
PackageEntry and MixFile; ShieldBattery/bw-chk's unit filename table.
No original game code is executed. All image outputs are local generated assets.
"""
import base64
import struct
from PIL import Image


def u16(data, offset):
    return struct.unpack_from('<H', data, offset)[0]


def mix_hash(name):
    raw = name.upper().encode('ascii')
    raw += bytes((-len(raw)) % 4)
    value = 0
    for (word,) in struct.iter_unpack('<I', raw):
        value = (((value << 1) | (value >> 31)) + word) & 0xffffffff
    return value


def read_mix(data):
    start = 4 if u16(data, 0) == 0 else 0
    flags = int.from_bytes(data[:4], 'little') if start else 0
    if flags & 0x20000:
        from Crypto.Cipher import Blowfish
        public = base64.b64decode('AihRvNoIbTn85FZRYNZRcT+i6KpU+maCsEqr3Q5q+LDB5tH7Tz2qQ38V')
        modulus = int.from_bytes(public[2:], 'big')
        key = b''.join(pow(int.from_bytes(data[4+i:44+i], 'little'), 65537, modulus)
                       .to_bytes(40, 'little')[:39] for i in (0, 40))[:56]
        cipher = Blowfish.new(key, Blowfish.MODE_ECB)
        count = u16(cipher.decrypt(data[84:92]), 0)
        length = ((6 + count * 12 + 7) // 8) * 8
        header = cipher.decrypt(data[84:84+length])
        base = 84 + length
        start = 0
    else:
        header = data
        count = u16(data, start)
        base = start + 6 + count * 12
    result = {}
    for index in range(count):
        key, offset, size = struct.unpack_from('<III', header, start + 6 + index * 12)
        if base + offset + size > len(data):
            raise ValueError('MIX entry outside archive')
        result[key] = data[base+offset:base+offset+size]
    return result


def decode_grp(data):
    count, width, height = struct.unpack_from('<HHH', data)
    if not 0 < count < 4096 or not 0 < width <= 1024 or not 0 < height <= 1024:
        raise ValueError('Invalid GRP dimensions')
    frames = []
    for frame in range(count):
        x, y, w, h, offset = struct.unpack_from('<BBBBI', data, 6 + frame * 8)
        if x + w > width or y + h > height: raise ValueError('GRP frame outside canvas')
        output = bytearray(width * height)
        for row in range(h):
            cursor = offset + u16(data, offset + row * 2)
            pixels = bytearray()
            while len(pixels) < w:
                code = data[cursor]
                cursor += 1
                if code & 128: pixels.extend(bytes(code & 127))
                elif code & 64:
                    pixels.extend(bytes([data[cursor]]) * (code & 63))
                    cursor += 1
                else:
                    if code == 0: raise ValueError('Empty GRP run')
                    pixels.extend(data[cursor:cursor+code])
                    cursor += code
                if len(pixels) > w: raise ValueError('GRP row overflow')
            output[(y+row)*width+x:(y+row)*width+x+w] = pixels
        frames.append(bytes(output))
    return width, height, frames


def lcw(data, offset, size):
    output = bytearray()
    cursor = offset
    while True:
        code = data[cursor]
        cursor += 1
        if code == 128: break
        if code < 128:
            length = (code >> 4) + 3
            source = len(output) - (((code & 15) << 8) + data[cursor])
            cursor += 1
            for i in range(length):
                if not 0 <= source+i < len(output): raise ValueError('Invalid LCW reference')
                output.append(output[source+i])
        elif code < 192:
            length = code & 63
            output.extend(data[cursor:cursor+length])
            cursor += length
        elif code == 254:
            length = u16(data, cursor)
            output.extend(bytes([data[cursor+2]]) * length)
            cursor += 3
        else:
            length = u16(data, cursor) if code == 255 else (code & 63) + 3
            if code == 255: cursor += 2
            source = u16(data, cursor)
            cursor += 2
            for i in range(length):
                if not 0 <= source+i < len(output): raise ValueError('Invalid LCW reference')
                output.append(output[source+i])
        if len(output) > size: raise ValueError('LCW overflow')
    if len(output) != size: raise ValueError('Incomplete LCW frame')
    return output


def xor_delta(data, offset, previous):
    output = bytearray(previous)
    cursor, dest = offset, 0
    while True:
        code = data[cursor]
        cursor += 1
        literal, repeated = False, False
        if code == 0:
            count = data[cursor]
            cursor += 1
            repeated = True
        elif code < 128:
            count, literal = code, True
        elif code > 128:
            dest += code & 127
            if dest > len(output): raise ValueError('XOR skip overflow')
            continue
        else:
            word = u16(data, cursor)
            cursor += 2
            if word == 0: break
            if word < 32768:
                dest += word
                if dest > len(output): raise ValueError('XOR long skip overflow')
                continue
            count = word & 16383
            repeated = bool(word & 16384)
            literal = not repeated
        if dest + count > len(output): raise ValueError('XOR frame overflow')
        if repeated:
            value = data[cursor]
            cursor += 1
            for i in range(count): output[dest+i] ^= value
        elif literal:
            for i in range(count): output[dest+i] ^= data[cursor+i]
            cursor += count
        dest += count
    return bytes(output)


def decode_shp(data):
    count, width, height = u16(data, 0), u16(data, 6), u16(data, 8)
    if not 0 < count < 4096 or not 0 < width <= 1024 or not 0 < height <= 1024:
        raise ValueError('Invalid SHP dimensions')
    headers = [struct.unpack_from('<IHH', data, 14 + i * 8) for i in range(count)]
    by_offset = {head[0] & 0xffffff: i for i, head in enumerate(headers)}
    frames, visiting = {}, set()
    def frame(index):
        if index in frames: return frames[index]
        if index in visiting or not 0 <= index < count: raise ValueError('SHP cyclic reference')
        visiting.add(index)
        word, reference, _ = headers[index]
        offset, mode = word & 0xffffff, word >> 24
        if mode == 128: result = bytes(lcw(data, offset, width * height))
        elif mode in (32, 64):
            base = index-1 if mode == 32 else by_offset[reference]
            result = xor_delta(data, offset, frame(base))
        else: raise ValueError(f'Unsupported SHP compression {mode}')
        visiting.remove(index)
        frames[index] = result
        return result
    return width, height, [frame(i) for i in range(count)]


def indexed_image(data, width, height, palette, shadow_index=None):
    image = Image.frombytes('P', (width, height), data)
    image.putpalette(palette)
    image.info['transparency'] = 0
    if shadow_index is not None:
        # Semantic palette index: genuine green pixels retain their colors.
        adjusted = bytearray(palette)
        adjusted[shadow_index*3:shadow_index*3+3] = bytes(3)
        image.putpalette(bytes(adjusted))
        image.info['transparency'] = bytes(0 if i == 0 else 110 if i == shadow_index else 255 for i in range(256))
    return image.convert('RGBA')
