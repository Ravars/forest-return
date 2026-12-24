"""Writes assets/ui/fonts/ui_symbols.ttf: the few arrows and shapes the UI uses that Godot's built-in font lacks.
Desktop borrows them from the system, a browser cannot. To add one, add it to GLYPHS and run: python tools/make_symbol_font.py"""
import os
import struct

UNITS = 1000


def flip(points):  # Left <-> right inside the same box, keeping the winding.
    right = max(x for x, _ in points) + min(x for x, _ in points)
    return [(right - x, y) for x, y in reversed(points)]


def turn(points):  # Right-pointing -> up-pointing.
    return [(350 + 80 - (y - 350), x - 70) for x, y in points]


def down(points):
    top = max(y for _, y in points) + min(y for _, y in points)
    return [(x, top - y) for x, y in reversed(points)]


# Clockwise outlines, y up.
ARROW = [(70, 385), (560, 385), (560, 560), (900, 350), (560, 140), (560, 315), (70, 315)]
BIG = [(90, 700), (760, 350), (90, 0)]
SMALL = [(90, 560), (480, 350), (90, 140)]
SMALL_UP = [(90, 170), (300, 540), (510, 170)]
GLYPHS = {
    0x2190: (970, flip(ARROW)), 0x2192: (970, ARROW),
    0x2191: (860, turn(ARROW)), 0x2193: (860, down(turn(ARROW))),
    0x2194: (1060, [(70, 350), (370, 560), (370, 385), (690, 385), (690, 560), (990, 350), (690, 140), (690, 315), (370, 315), (370, 140)]),
    0x25A0: (780, [(90, 650), (690, 650), (690, 50), (90, 50)]),
    0x25B4: (600, SMALL_UP), 0x25BE: (600, down(SMALL_UP)),
    0x25B6: (850, BIG), 0x25C0: (850, flip(BIG)),
    0x25B8: (570, SMALL), 0x25C2: (570, flip(SMALL)),
    0x25C6: (780, [(390, 700), (740, 350), (390, 0), (40, 350)]),
}


def glyph(points):
    xs, ys = [p[0] for p in points], [p[1] for p in points]
    data = struct.pack(">hhhhh", 1, min(xs), min(ys), max(xs), max(ys)) + struct.pack(">HH", len(points) - 1, 0)
    data += bytes([1] * len(points))
    for axis in (xs, ys):
        last = 0
        for value in axis:
            data += struct.pack(">h", value - last)
            last = value
    return data + b"\0" * (-len(data) % 4)


def build():
    codes = sorted(GLYPHS)
    shapes = [(600, [(80, 700), (520, 700), (520, 0), (80, 0)])] + [GLYPHS[c] for c in codes]
    glyf, loca = b"", [0]
    for _, points in shapes:
        glyf += glyph(points)
        loca.append(len(glyf))
    count = len(shapes)
    everything = [p for _, points in shapes for p in points]
    box = (min(p[0] for p in everything), min(p[1] for p in everything), max(p[0] for p in everything), max(p[1] for p in everything))
    widest = max(w for w, _ in shapes)

    segments = [(c, c, (i + 1 - c) & 0xFFFF) for i, c in enumerate(codes)] + [(0xFFFF, 0xFFFF, 1)]
    n = len(segments)
    power = 1
    while power * 2 <= n:
        power *= 2
    body = struct.pack(">HHHH", n * 2, power * 2, power.bit_length() - 1, n * 2 - power * 2)
    body += b"".join(struct.pack(">H", s[1]) for s in segments) + b"\0\0"
    body += b"".join(struct.pack(">H", s[0]) for s in segments)
    body += b"".join(struct.pack(">H", s[2]) for s in segments) + b"\0\0" * n
    cmap = struct.pack(">HHHHI", 0, 1, 3, 1, 12) + struct.pack(">HHH", 4, len(body) + 6, 0) + body

    texts = {1: "UI Symbols", 2: "Regular", 3: "UI Symbols 1", 4: "UI Symbols", 5: "Version 1.0", 6: "UISymbols"}
    records, strings = b"", b""
    for key, text in texts.items():
        raw = text.encode("utf-16-be")
        records += struct.pack(">HHHHHH", 3, 1, 0x409, key, len(raw), len(strings))
        strings += raw
    os2 = struct.pack(">HhHHHhhhhhhhhhhh", 4, 700, 400, 5, 0, 650, 600, 0, 75, 650, 600, 0, 350, 50, 300, 0)
    os2 += bytes(10) + struct.pack(">IIII", 0, 0, 0, 0) + b"FRTN" + struct.pack(">HHH", 0x40, codes[0], codes[-1])
    os2 += struct.pack(">hhhHH", 800, -200, 90, 1000, 300) + struct.pack(">II", 1, 0) + struct.pack(">hhHHH", 500, 700, 0, 32, 1)
    tables = {
        b"OS/2": os2,
        b"cmap": cmap,
        b"glyf": glyf,
        b"head": struct.pack(">IIIIHHQQhhhhHHhhh", 0x10000, 0x10000, 0, 0x5F0F3CF5, 3, UNITS, 0, 0, *box, 0, 8, 2, 1, 0),
        b"hhea": struct.pack(">IhhhHhhhhhhhhhhhH", 0x10000, 800, -200, 90, widest, 0, 0, box[2], 1, 0, 0, 0, 0, 0, 0, 0, count),
        b"hmtx": b"".join(struct.pack(">Hh", w, min(p[0] for p in points)) for w, points in shapes),
        b"loca": b"".join(struct.pack(">I", at) for at in loca),
        b"maxp": struct.pack(">IHHHHHHHHHHHHHH", 0x10000, count, max(len(p) for _, p in shapes), 1, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0),
        b"name": struct.pack(">HHH", 0, len(texts), 6 + len(records)) + records + strings,
        b"post": struct.pack(">IIhhIIIII", 0x30000, 0, -75, 50, 0, 0, 0, 0, 0),
    }
    power = 8
    out = struct.pack(">IHHHH", 0x10000, len(tables), power * 16, 3, len(tables) * 16 - power * 16)
    at, payload = 12 + 16 * len(tables), b""
    for tag in sorted(tables):
        data = tables[tag]
        padded = data + b"\0" * (-len(data) % 4)
        total = sum(struct.unpack(">%dI" % (len(padded) // 4), padded)) & 0xFFFFFFFF
        out += tag + struct.pack(">III", total, at + len(payload), len(data))
        payload += padded
    return out + payload


if __name__ == "__main__":
    target = os.path.join(os.path.dirname(__file__), "..", "assets", "ui", "fonts", "ui_symbols.ttf")
    with open(target, "wb") as file:
        file.write(build())
    print("Wrote", os.path.normpath(target))
