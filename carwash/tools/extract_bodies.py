# python3 tools/extract_bodies.py <файл.rbxl> <куда.rbxl>
# Убирает из файла Studio служебные свойства Tags, на которых спотыкается lune.
import sys, struct, lz4.block, zstandard
b = open(sys.argv[1], 'rb').read()
out = bytearray(b[:32]); i = 32; n = 0
while i < len(b):
    name, c, u, r = struct.unpack('<4sIII', b[i:i+16])
    size = c or u
    raw = b[i+16:i+16+size]
    if name == b'PROP':
        d = raw if not c else zstandard.ZstdDecompressor().decompress(raw, max_output_size=u) if raw[:4] == b'\x28\xb5\x2f\xfd' else lz4.block.decompress(raw, uncompressed_size=u)
        k = struct.unpack('<I', d[4:8])[0]
        if d[8:8+k] == b'Tags':
            i += 16 + size; n += 1; continue
    out += b[i:i+16+size]; i += 16 + size
open(sys.argv[2], 'wb').write(out); print('убрано свойств:', n)
