"""Decode original Badlands megatiles from CV5 / VX4 / VR4 / WPE."""
import struct
from PIL import Image
from native_sprites import indexed_image


def megatile(vx4, vr4, palette, index):
    if index * 32 + 32 > len(vx4): raise ValueError('Megatile outside VX4')
    tile = Image.new('RGBA', (32,32))
    for cell, value in enumerate(struct.unpack_from('<16H', vx4, index*32)):
        offset = (value >> 1)*64
        if offset + 64 > len(vr4): raise ValueError('Minitile outside VR4')
        part = indexed_image(vr4[offset:offset+64],8,8,palette)
        part.putalpha(255)  # Terrain palette index 0 is opaque.
        if value & 1: part = part.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        tile.paste(part,(cell%4*8,cell//4*8))
    return tile


def export_terrain(archive, root, destination, pack_frames):
    base = root + 'tileset/badlands.'
    cv5,vx4,vr4,wpe = [archive.read(base+ext) for ext in ('cv5','vx4','vr4','wpe')]
    palette = bytes(v for i,v in enumerate(wpe) if i%4 != 3)
    # Paired left/right dirt groups; use only the eight common terrain variations.
    ids = [v for group in (2,3) for v in struct.unpack_from('<16H',cv5,group*52+20)[:8]]
    rects = pack_frames([megatile(vx4,vr4,palette,i) for i in ids],destination)
    return {'texture':'sc_badlands','frames':rects,'source':'badlands','groups':[2,3]}
