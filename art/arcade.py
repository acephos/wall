#!/usr/bin/env python3
"""Draws every sprite of the gaming wall into scene/arcade.png. Needs Pillow: `uv run --with pillow art/arcade.py`.

Cells are 32 x 24, eight in a row; a figure stands on the middle of the bottom edge. Below them the digits (30 x 42) and big things.
"""
import os
from PIL import Image

W, H, COLS = 32, 24, 8
atlas = Image.new("RGBA", (320, 256))
C = {
    "K": "#170b2e", "k": "#33205c",                       # outline
    "H": "#3a2f8f", "h": "#6a63d8",                       # hair
    "S": "#ffd0a0", "s": "#e08f6a",                       # skin
    "W": "#fff8e4", "w": "#b9b4e6",
    "R": "#ff3b6b", "r": "#a81c57",                       # scarf: the shader dyes these by level
    "B": "#2ec8dc", "b": "#1a6fae",                       # tunic
    "G": "#ffc545", "g": "#c4702b",                       # gloves, boots, gold
    "L": "#f0fdff", "l": "#86d8ff",                       # blade
    "M": "#c04bff", "m": "#6a21b0", "P": "#ff62c8",       # bugs
    "A": "#7dff8a", "a": "#22a35c",
    "Y": "#ffe98a", "O": "#ff8a3c", "o": "#b8432f", "D": "#0b0620",
}
C = {k: tuple(int(v[i:i + 2], 16) for i in (1, 3, 5)) + (255,) for k, v in C.items()}


def draw(rows, x, y, swap=None):
    for j, row in enumerate(rows):
        for i, ch in enumerate(row):
            if ch != "." and ch != " ":
                atlas.putpixel((x + i, y + j), C[(swap or {}).get(ch, ch)])


def cell(n, parts):
    """parts: (rows, dx, dy), dx from the middle and dy up from the bottom edge of the first row's figure"""
    x0, y0 = n % COLS * W, n // COLS * H
    for rows, dx, dy, *swap in parts:
        draw(rows, x0 + W // 2 + dx, y0 + H - dy - len(rows), *swap)


HEAD = """
...KKKKKKK...
..KhhhhhHHKK.
.KhhHHHHHHHHK
.KhHHHHHHHHHK
KHHHHHHSHSSHK
KHHHHSSSSSSSK
KHHSHSSKSSKSK
.KHSSSSKSSKSK
.KKHSSSSSSSK.
...KsSSSSsK..
""".split()
BLINK = HEAD[:6] + ["KHHSHSSSSSSSK", ".KHSSSSKSSKSK"] + HEAD[8:]
BODY = """
.KRRRRRRK.
KBBRRRBBBK
KGBBWBBBGK
KGKBBBBKGK
.KKbbbbKK.
""".split()
BODY2 = """
.KRRRRRRK.
KBBRRRBBBK
KBGBWBBGBK
.KKBBBBKK.
..KbbbbK..
""".split()
LEGS = [
    ["..KbKKbK..", ".KbbKKbbK.", "KGGK..KGGK", "KKK...KKK."],
    ["..KbbbbK..", "..KbbKbK..", "..KKGGGK..", "....KKKK.."],
    ["..KbbKbK..", ".KbbKKbbK.", ".KGK.KGGK.", "..K...KKK."],
    ["..KbbbbK..", "..KbKbbK..", "..KGGGKK..", "..KKKK...."],
]
STAND = ["..KbbbbK..", "..KbKKbK..", "..KGKKGGK.", "..KKKKKKK."]
SIT = ["..KbbbbbK.", "...KKKbGGK", ".....KKKK."]
FLY = [["......RR", "..RRRRRr", "RRRrrrr.", "rr......"], ["..RR....", "RRRRRRR.", "rr.rrRRr", "......r."], ["........", "RRRRRRRr", ".rrrrRRr", ".......r"]]
HANG = ["..RRr", ".RRr.", ".Rr..", "RRr..", "Rr..."]
SWORD = ["......KK", ".....KLK", "....KLlK", "...KLlK.", "K.KLlK..", "GKLlK...", ".GKK....", "GgG....."]
SWING = ["KKKKKKKKKK..", "GLLLLLLLLLK.", "GllllllllKK.", "KKKKKKKKK..."]


def hero(n, legs, body=BODY, head=HEAD, up=0, tail=None, extra=()):
    parts = [(HANG if tail is None else FLY[tail], -9 if tail is None else -13, up + 5 if tail is None else up + 7)]
    parts += [(legs, -5, up), (body, -5, up + len(legs) - 1), (head, -6, up + len(legs) + 3)]
    cell(n, parts + list(extra))


for i in range(4):  # 0-3 running
    hero(i, LEGS[i], BODY if i % 2 else BODY2, up=[0, 1, 0, 1][i], tail=i % 3)
hero(4, LEGS[2], ["KGRRRRRRGK"] + BODY[1:2] + ["KBBBWBBBBK"] + BODY[3:], up=1, tail=1)  # jumping
hero(5, STAND)                                                         # standing
hero(6, STAND, head=BLINK)
hero(7, SIT, BODY2)                                                    # sitting on the clock
hero(8, LEGS[0], BODY, tail=0, extra=[(SWORD, 3, 7)])                  # sword up
hero(9, LEGS[2], BODY2, tail=1, extra=[(SWING, 4, 5)])                 # and through
hero(10, STAND, ["KGRRRRRRGK"] + BODY[1:2] + ["KBBBWBBBBK"] + BODY[3:], extra=[(SWORD, 3, 11)])  # cheering

BUG = ["..K......K..", "...K....K...", "..KKKKKKKK..", ".KMMKMMMMMK.", "KMMMKMWWMWWK", "KMPMKMWDMWDK", "KmMMKMMMMMMK", ".KmmKmmmmmK."]
FEET = [[".K.KK..KK.K.", "K..K....K..K"], ["..KK.KK.KK..", "..K..K...K.."]]
for i in range(2):  # 11, 12 violet; 13, 14 green
    cell(11 + i, [(BUG + FEET[i], -6, 0)])
    cell(13 + i, [(BUG + FEET[i], -6, 0, {"M": "A", "m": "a", "P": "Y"})])
WING = [["KKK......KKK", "KwwK....KwwK", ".KwwK..KwwK."], ["............", "KKKK....KKKK", "KwwwK..KwwwK"]]
for i in range(2):  # 15, 16 a flying one
    cell(15 + i, [(BUG[2:] , -6, 1 - i, {"M": "O", "m": "o", "P": "Y"}), (WING[i], -6, 6 - i)])
COIN = [["..KKKK..", ".KYYYGK.", "KYWGGGgK", "KYGGGGgK", "KYGGGGgK", "KYGGGGgK", ".KGGggK.", "..KKKK.."],
        ["..KKK...", ".KYGGK..", ".KWGgK..", ".KYGgK..", ".KYGgK..", ".KYGgK..", ".KGGgK..", "..KKK..."],
        ["...KK...", "..KWGK..", "..KYGK..", "..KYGK..", "..KYGK..", "..KYGK..", "..KGgK..", "...KK..."]]
for i in range(3):  # 17-19
    cell(17 + i, [(COIN[i], -4, 0)])
FIRE = [["....O...", "...OO...", "..OYO.O.", ".OOYYOO.", ".OYWYYO.", "OOYWWYOO", ".KoKKoK.", "KooKKooK"],
        ["..O.....", "..OO.O..", ".O.OOO..", ".OOYYO..", "OOYYYYO.", "OYYWWYOO", ".KoKKoK.", "KooKKooK"]]
for i in range(2):  # 20, 21
    cell(20 + i, [(FIRE[i], -4, 0)])
CROWN = ["G..G..G", "GGGGGGG", "GYGRGYG"]
cell(22, [(CROWN, -3, 0)])
cell(23, [(["...W...", "...Y...", "..WYW..", "WYYWYYW", "..WYW..", "...Y...", "...W..."], -3, 0)])  # a spark

# ---- the digits: every one built of blocks
FONT = {0: "01110 10001 10011 10101 11001 10001 01110", 1: "00100 01100 00100 00100 00100 00100 01110", 2: "01110 10001 00001 00110 01000 10000 11111",
        3: "11110 00001 00001 01110 00001 00001 11110", 4: "00010 00110 01010 10010 11111 00010 00010", 5: "11111 10000 11110 00001 00001 10001 01110",
        6: "00110 01000 10000 11110 10001 10001 01110", 7: "11111 00001 00010 00100 01000 01000 01000", 8: "01110 10001 10001 01110 10001 10001 01110",
        9: "01110 10001 10001 01111 00001 00010 01100"}
FONT[0] = "01110 10001 10001 10001 10001 10001 01110"
WARM = ["#fffdf0", "#fff3c4", "#ffe08a", "#ffc65a", "#ffa548", "#ff8149", "#f95d59"]
COOL = ["#f4ffff", "#cffaff", "#98eeff", "#62d6ff", "#4bb0ff", "#5a86ff", "#7a63f5"]


def shade(c, by):
    c = [int(c[i:i + 2], 16) for i in (1, 3, 5)]
    return tuple(max(0, min(255, round(v * by if by <= 1 else v + (255 - v) * (by - 1)))) for v in c) + (255,)


for bank, ramp in enumerate((WARM, COOL)):
    for d, rows in FONT.items():
        for j, row in enumerate(rows.split()):
            for i, on in enumerate(row):
                if on == "1":
                    for y in range(6):
                        for x in range(6):
                            c = shade(ramp[j], 1.55 if (y == 0 and x < 5) or (x == 0 and y < 5) else 0.62 if y == 5 or x == 5 else 1)
                            if x == 1 and y == 1:
                                c = shade(ramp[j], 1.9)
                            atlas.putpixel((d * 32 + i * 6 + x, 76 + bank * 44 + j * 6 + y), c)

# ---- the castle, 44 x 40 at (0, 168), and the whale, 60 x 26 at (48, 168)
def box(x, y, w, h, c):
    for j in range(h):
        for i in range(w):
            atlas.putpixel((x + i, y + j), c)


hexa = lambda v: tuple(int(v[i:i + 2], 16) for i in (1, 3, 5)) + (255,)
base, lit, dark, window = hexa("#2c1a5c"), hexa("#5b36a0"), hexa("#1d1044"), hexa("#ffd873")
X, Y = 0, 168
def tower(x, y, w, h, roof):
    box(X + x, Y + y, w, h, base)
    box(X + x + w - 1, Y + y, 1, h, lit)
    box(X + x, Y + y, 1, h, dark)
    if roof:
        for j in range(roof):
            half = (j + 1) * (w + 2) / 2 / roof
            for i in range(int(x + w / 2 - half), int(x + w / 2 + half + .5)):
                atlas.putpixel((X + i, Y + y - roof + j), lit if i > x + w / 2 else dark)
    else:
        for i in range(0, w, 3):
            box(X + x + i, Y + y - 2, 2, 2, base)
tower(4, 22, 34, 18, 0)
tower(1, 16, 7, 24, 7)
tower(34, 14, 7, 26, 8)
tower(15, 11, 11, 29, 10)
for x, y in ((4, 20), (36, 19), (37, 26), (19, 15), (22, 15), (20, 22), (10, 27), (29, 27), (4, 28)):
    box(X + x, Y + y, 1, 2, window)
box(X + 18, Y + 33, 5, 7, dark); box(X + 19, Y + 32, 3, 1, dark)

WHALE = Image.new("RGBA", (60, 28))
for y in range(28):
    for x in range(60):
        b = ((x - 38) / 21) ** 2 + ((y - 14) / 10.5) ** 2          # body
        t = abs(y - 13 + (22 - x) * .18) < max(0, (x - 6) * .33) and x < 26  # tail stem
        f = x < 11 and abs(abs(y - 10.5) - (11 - x) * .62) < 1.9     # flukes
        fin = 30 < x < 42 and 22 < y < 22 + (42 - x) * .5
        if b < 1 or t or f or fin:
            belly = y > 17 + (x - 38) * .05 and b < 1
            c = "#8f7bff" if y < 7 + abs(x - 38) * .16 and b < 1 else "#d8cfff" if belly and (x % 3) else "#5a46d6"
            WHALE.putpixel((x, y), hexa(c))
for x, y, c in ((49, 12, "#170b2e"), (50, 12, "#170b2e"), (49, 13, "#170b2e"), (50, 11, "#fff8e4")):
    WHALE.putpixel((x, y), hexa(c))
for s in ((30, 8), (36, 6), (41, 9), (27, 12), (34, 11), (22, 13)):
    WHALE.putpixel(s, hexa("#c9f7ff"))
atlas.alpha_composite(WHALE, (48, 168))

out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "scene", "arcade.png")
atlas.save(out, optimize=True)
print(os.path.getsize(out), "bytes")
