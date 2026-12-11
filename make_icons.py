"""Generate the code-drawn power icon with only the Python standard library."""
from pathlib import Path
import math
import struct
import sys
import zlib

def chunk(kind, data):
    return struct.pack('>I', len(data)) + kind + data + struct.pack('>I', zlib.crc32(kind + data) & 0xffffffff)

def draw(size, path):
    rows = bytearray()
    for y in range(size):
        rows.append(0)
        for x in range(size):
            coverage = 0
            for sy in range(4):
                for sx in range(4):
                    px = (x + (sx+.5)/4)/size-.5
                    py = (y + (sy+.5)/4)/size-.51
                    radius = math.hypot(px, py)
                    ring = abs(radius-.255) < .034 and (py > -.18 or abs(px) > .135)
                    stem = abs(px) < .034 and -.31 <= py <= -.035
                    if ring or stem: coverage += 1
            t = y/max(size-1,1)
            base = (round(27-15*t), round(51-29*t), round(79-43*t))
            rows.extend(round(v+(245-v)*coverage/16) for v in base)
    ihdr = struct.pack('>IIBBBBB', size,size,8,2,0,0,0)
    path.write_bytes(b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR',ihdr) + chunk(b'IDAT',zlib.compress(rows,9)) + chunk(b'IEND',b''))

if __name__ == '__main__':
    root = Path(sys.argv[1])
    for name, size in [('AppIcon60@2x.png',120),('AppIcon60@3x.png',180),('AppIcon76.png',76),('AppIcon76@2x.png',152),('AppIcon83.5@2x.png',167)]:
        draw(size,root/name)
