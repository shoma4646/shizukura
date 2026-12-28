"""魔女の地下庭園に出てくる生き物、草、小物を1枚の絵にまとめて生成する。

1マス=24px。横にコマ、縦に種類を並べ、位置はcreatures.jsonに書き出す。
横向きの生き物はすべて右向きで描く。

使い方: python3 tools/generate_garden_creatures.py （Pillowとnumpyが必要）
"""

import json
import math
from pathlib import Path

from PIL import Image

from garden_canvas import Canvas

OUT = Path(__file__).resolve().parent.parent / "assets" / "garden"
FRAMES = 6
SHEET_WIDTH = 480

INK = "#1b1128"
SKIN = ["#a65a62", "#d98d78", "#f6c49c", "#ffe2bd"]
HAIR = ["#46608a", "#6f93b8", "#a5cbd8", "#dcf5ee"]
ROBE = ["#2c1b4d", "#432a70", "#613f98", "#8a60c0"]
HAT = ["#21143d", "#35225f", "#503585", "#7350ad"]
GOLD = ["#8a5024", "#cf8a35", "#ffc95c", "#fff0a8"]
MINT = ["#1f9c80", "#3fdca4", "#7dffc8", "#dcfff0"]
LEAF = ["#1d4a45", "#2f7358", "#58a566", "#9ddb7c"]
BARK = ["#33222f", "#553a3e", "#7d5a4c", "#a98460"]
MOSS = ["#24504c", "#3a7a5f", "#64ab6e", "#a6d984"]
CREAM = ["#8c7a6c", "#c4ae8c", "#ece0b8", "#fffbe0"]
FIRE = ["#d8402c", "#ff7a2e", "#ffb83d", "#fff2a0"]
MANE = ["#8f2436", "#d3412f", "#ff7f35", "#ffc451"]
FUR = ["#6e2a35", "#ad4a3c", "#e07d4c", "#ffb977"]
ROT = ["#33493a", "#587546", "#8aa858", "#c9dc8a"]
RAGS = ["#2c2637", "#453b52", "#675973", "#8d7d94"]
CLOTH = ["#756a7d", "#aa9ea2", "#dcd2c4", "#fff8e6"]
COAT = ["#241a2c", "#43273a", "#6b3b43", "#98604f"]
HATTER = ["#1a1524", "#30263a", "#4b3d50", "#6f5f6c"]
RED = ["#5d1f33", "#97313c", "#cc5145"]
IRON = ["#1f2233", "#353b52", "#565f7a", "#8b98ac"]
IMPS = {
    "leaf": ["#a36a24", "#e0a336", "#ffd65c", "#fff3a6"],
    "fire": ["#99382e", "#dd6238", "#ff9a52", "#ffd793"],
    "water": ["#31609c", "#4c97cf", "#83cdf2", "#d5f6ff"],
}
GRASS = {
    "leaf": (LEAF, MINT),
    "fire": (["#4d2433", "#80363a", "#b85a3e", "#e58d50"], ["#d9442f", "#ff7030", "#ff9c40", "#ffe08a"]),
    "water": (["#1e3a61", "#2c5d8c", "#4489b5", "#7bbcd6"], ["#2f64d8", "#459cff", "#7cc8ff", "#d4f0ff"]),
}


def wave(frame: int, shift: float = 0.0) -> float:
    return math.sin((frame / FRAMES + shift) * math.tau)


def witch(f: int) -> Canvas:
    """庭の主。よれた帽子に草が芽吹いている、魔女の中の変わり者。"""
    c = Canvas(44, 54)
    b = round(0.8 * wave(f))
    sway = wave(f, 0.2)
    # 後ろ髪は腰まで届き、先が外へはねる
    c.ball(21.5, 29 + b, 11.4, 10, HAIR, z=-7)
    c.tube([(12.5, 30 + b), (10, 39 + b), (6.5 + sway, 45)], [4.4, 3.6, 0.9], HAIR, z=-4)
    c.tube([(30.5, 30 + b), (32, 39 + b), (34.5 + sway, 44)], [4.4, 3.4, 0.9], HAIR, z=-4)
    # 靴とローブ
    c.ball(18, 51, 3, 2, BARK, z=2)
    c.ball(25, 51, 3, 2, BARK, z=2)
    c.skirt(21.5, 35 + b, 50, 4.4, 11, ROBE, z=0, folds=3)
    c.skirt(21.5, 47.4, 49, 10.4, 11, GOLD, z=1)
    c.skirt(21.5, 37 + b, 48, 1.4, 4.4, ROBE[2:] + [ROBE[3]], z=9, bias=-0.1)
    c.tube([(17.6, 41 + b * 0.5), (21.5, 41.8 + b * 0.5), (25.4, 41 + b * 0.5)], [1.1, 1.2, 1.1], GOLD, z=12)
    # 首元のリボン
    c.shape([(21, 37 + b), (16.4, 34.8 + b), (16.4, 39.6 + b)], RED, z=14, facing=(-0.4, -0.4, 0.6))
    c.shape([(22, 37 + b), (26.6, 34.8 + b), (26.6, 39.6 + b)], RED, z=14, facing=(0.3, -0.1, 0.6))
    c.ball(21.5, 37.2 + b, 1.7, 1.7, MINT, z=16, glow=0.9)
    # 袖と、灯りの付いた杖
    c.tube([(16, 38 + b), (11.8, 42 + b)], [2.2, 3.2], ROBE, z=8)
    c.ball(11, 43.8 + b, 1.7, 1.6, SKIN, z=11)
    c.tube([(27, 38 + b), (33, 40 + b)], [2.2, 3.2], ROBE, z=8)
    c.tube([(36, 52), (35.4, 34), (36.8, 25), (39.8, 23.5), (40.4, 27)], [1, 1, 1.1, 1, 0.8], BARK, z=10)
    c.ball(35.4, 40 + b, 1.8, 1.7, SKIN, z=12)
    c.ball(38.4, 29.4, 2.6, 2.8, MINT, z=11, glow=1.0, bias=0.15)
    # 顔
    c.ball(21.5, 28 + b, 8.8, 7.8, SKIN, z=2, bias=0.2)
    for x, tip in ((14.5, 27), (17.5, 26), (21, 25.4), (24.6, 26), (28, 27)):
        c.tube([(x * 0.7 + 6.4, 19 + b), (x, tip + b)], [3, 0.8], HAIR, z=9)
    c.tube([(13.4, 25 + b), (12.4, 32 + b), (13.4, 38 + b)], [2, 2, 0.7], HAIR, z=8)
    c.tube([(29.6, 25 + b), (30.6, 32 + b), (29.6, 38 + b)], [2, 2, 0.7], HAIR, z=8)
    for x in (17, 25):
        if f == 5:
            c.dots("#7a3f55", (x - 1, 30 + b), (x, 31 + b), (x + 1, 31 + b), (x + 2, 30 + b))
        else:
            c.dots(INK, (x, 28 + b), (x + 1, 28 + b), (x, 29 + b), (x + 1, 29 + b))
            c.dots("#2c8f80", (x, 30 + b), (x + 1, 30 + b))
            c.dots("#7fe8c8", (x, 31 + b), (x + 1, 31 + b))
            c.dots("#ffffff", (x, 28 + b))
            c.dots(INK, (x - 1 if x < 21 else x + 2, 28 + b))
    c.dots("#f59a90", (15, 32 + b), (16, 32 + b), (27, 32 + b), (28, 32 + b))
    c.dots("#a34a58", (21, 33 + b), (22, 33 + b))
    # 帽子
    c.ball(21.5, 21 + b, 17, 4, HAT, z=12, rz=4, turn=-0.06)
    c.tube([(21.5, 18.6 + b), (20.5, 12 + b), (24, 6 + b), (30, 4.5 + b), (32 + sway, 8 + b)], [8.4, 6.2, 3.8, 2.3, 1.2], HAT, z=12)
    c.tube([(13.4, 18.4 + b), (21.5, 20 + b), (29.6, 18 + b)], [1.3, 1.5, 1.3], GOLD, z=19)
    # 帽子に芽吹いた草
    c.tube([(15, 17 + b), (12.5, 11 + b), (10 + sway, 8 + b)], [0.8, 0.7, 0.6], LEAF, z=20)
    c.ball(9.6 + sway, 6.8 + b, 2.3, 2.3, MINT, z=20, glow=1.0, bias=0.15)
    c.ball(12, 14 + b, 2.4, 1.2, LEAF, z=20, turn=0.6, bias=0.2)
    c.ball(16.5, 13.4 + b, 2.2, 1.2, LEAF, z=20, turn=-0.7, bias=0.2)
    return c


def imp(f: int, kind: str) -> Canvas:
    """使い魔。大きな耳で跳ねる。食べた草の色に染まる。"""
    ramp = IMPS[kind]
    c = Canvas(24, 26)
    hop = abs(wave(f, 0.0)) * 3.2
    squash = 0.8 if hop < 0.6 else 0.0
    y = 17.5 - hop + squash
    c.tube([(5.5, y + 3), (2.6, y + 0.5), (3.4, y - 3 + hop * 0.3)], [1.3, 1.1, 1.5], ramp, z=-3)
    for x, lean in ((8, -1.8), (15.6, 1.8)):
        c.tube([(x, y - 4), (x + lean, y - 9.5 + hop * 0.5)], [2.5, 0.9], ramp, z=-1)
        c.tube([(x, y - 5), (x + lean * 0.8, y - 8 + hop * 0.5)], [1.0, 0.6], ["#7c3550", "#b85a68"], z=2)
    c.ball(9, 23.4 - hop * 0.7, 2, 1.5, ramp, z=2)
    c.ball(15, 23.4 - hop * 0.7, 2, 1.5, ramp, z=2)
    c.ball(12, y, 7.4 + squash, 6.4 - squash, ramp, z=1)
    c.ball(13, y + 2.8, 4.4, 2.6, CREAM, z=5, bias=0.1)
    iy = int(y)
    for x in (10, 16):
        c.dots(INK, (x, iy - 1), (x, iy), (x + 1, iy - 1), (x + 1, iy))
        c.dots("#ffffff", (x, iy - 1))
    c.dots("#8a3d52", (13, iy + 2), (14, iy + 2))
    return c


def legs(c: Canvas, spots, ground: float, top: float, f: int, ramp, hoof, width: float, stride: float) -> None:
    for x, z, shift in spots:
        swing = wave(f, shift)
        lift = max(0.0, wave(f, shift + 0.25)) * stride * 0.45
        foot = x + swing * stride
        c.tube([(x, top), (x + swing * stride * 0.3 + 0.8, (top + ground) / 2), (foot, ground - lift)], [width * 1.5, width, width * 0.8], ramp, z=z)
        c.ball(foot + 0.5, ground - lift, width * 1.05, width * 0.8, hoof, z=z + 1)


def stag(f: int) -> Canvas:
    """苔角の大鹿。角に草の灯りが実る。"""
    c = Canvas(66, 64)
    b = wave(f * 2 % FRAMES) * 0.7
    legs(c, [(19, -9, 0.5), (39, -9, 0.0)], 60, 45, f, MOSS[:3], BARK, 2.0, 3.4)
    legs(c, [(15, 4, 0.0), (43, 4, 0.5)], 61, 44, f, MOSS, BARK, 2.2, 3.4)
    c.tube([(9, 35 + b), (5, 33 + b), (4, 37 + b + wave(f))], [2.6, 2.4, 1.2], CREAM, z=-2)
    c.ball(18, 39 + b, 11, 9.4, MOSS, z=0)
    c.ball(30, 38 + b, 13, 8.8, MOSS, z=0)
    c.ball(41, 36 + b, 9, 9.6, MOSS, z=1)
    c.ball(29, 44 + b, 14, 4, CREAM, z=3, bias=-0.1)
    # 背に生えた草
    for x, h in ((13, 4), (18, 6), (23, 4), (28, 6), (33, 4)):
        c.tube([(x, 32 + b), (x + wave(f, x * 0.1), 31 - h + b)], [1.6, 0.6], LEAF, z=5, bias=0.2)
    c.ball(18 + wave(f, 1.8), 24 + b, 1.5, 1.5, MINT, z=8, glow=0.9)
    c.ball(28 + wave(f, 2.8), 24 + b, 1.5, 1.5, MINT, z=8, glow=0.9)
    # 首と頭
    c.tube([(43, 34 + b), (49, 25 + b)], [7, 4.6], MOSS, z=4)
    c.tube([(46, 38 + b), (50, 30 + b)], [4.6, 3.4], CREAM, z=7)
    c.tube([(49, 23 + b), (58, 26 + b)], [5, 2.8], MOSS, z=8)
    c.ball(59.6, 26.6 + b, 1.6, 1.5, [INK, "#4a3040"], z=12)
    c.tube([(46, 21 + b), (41, 19.6 + b)], [2.2, 0.9], MOSS, z=9)
    c.dots(INK, (52, 22 + b), (53, 22 + b), (52, 23 + b), (53, 23 + b))
    c.dots("#d8ffe8", (53, 22 + b), glow=0.8)
    # 角
    for z, dx, ramp in ((-6, 4, BARK[:3]), (10, 0, BARK)):
        base = 48 + dx
        c.tube([(base, 19 + b), (base - 4, 12 + b), (base - 3, 4 + b)], [1.6, 1.3, 0.8], ramp, z=z)
        c.tube([(base - 4, 12 + b), (base - 11, 11 + b), (base - 13, 7 + b)], [1.2, 1, 0.7], ramp, z=z)
        c.tube([(base - 1.5, 15 + b), (base + 5, 12 + b), (base + 7, 8.6 + b)], [1.2, 1, 0.7], ramp, z=z)
        for x, y, r in ((base - 3, 3.4, 2.2), (base - 13, 6.4, 1.9), (base + 7, 8, 1.8), (base - 8, 9.6, 1.3)):
            c.ball(x, y + b, r, r, MINT, z=z + 3, glow=1.0, bias=0.1)
    return c


def lion(f: int) -> Canvas:
    """かまど獅子。たてがみが炎で、喉の奥が熾火のように光る。"""
    c = Canvas(62, 52)
    b = wave(f * 2 % FRAMES) * 0.7
    legs(c, [(17, -9, 0.5), (35, -9, 0.0)], 47.5, 36, f, FUR[:3], FUR[:2], 2.8, 3)
    legs(c, [(12, 4, 0.0), (38, 4, 0.5)], 48.5, 36, f, FUR, FUR[1:], 3.1, 3)
    w = wave(f)
    c.tube([(7, 29 + b), (2.8, 23 + b), (5 + w, 15 + b)], [2.4, 1.6, 1.3], FUR, z=-4)
    c.ball(5.5 + w, 11.5 + b, 3.2, 4.2, FIRE, z=0, glow=1.0, bias=0.1)
    c.ball(15, 31 + b, 10.5, 9, FUR, z=0)
    c.ball(27, 31 + b, 13, 8.6, FUR, z=0)
    c.ball(26, 36.5 + b, 12, 3.6, FUR[1:], z=4)
    # たてがみは外から内へ3重に置く
    for ring, (radius, size, ramp, glow, z) in enumerate(((14, 4.4, MANE[:3], 0.3, 3), (10.4, 4.2, MANE[1:], 0.45, 8), (7.4, 4, FIRE, 0.7, 10))):
        for i in range(12):
            a = i / 12 * math.tau + ring * 0.26
            flick = wave(f, i * 0.37 + ring * 0.2) * 1.5
            x = 41 + math.cos(a) * (radius + flick * 0.6) - max(0.0, -math.sin(a)) * 2.4
            y = 23 + b + math.sin(a) * (radius + flick) * 0.95 - max(0.0, -math.sin(a)) * 2.4
            c.ball(x, y, size, size, ramp, z=z, glow=glow)
    c.ball(35.5, 14 + b, 2.6, 2.8, FUR, z=14)
    c.ball(47, 14 + b, 2.6, 2.8, FUR, z=14)
    c.ball(42.5, 23 + b, 8.6, 8, FUR, z=12, bias=0.12)
    c.ball(46.5, 27 + b, 5.6, 3.8, CREAM, z=17, bias=0.1)
    c.ball(48.5, 24.4 + b, 2, 1.4, [INK, "#5a2a3a"], z=21)
    for x in (39, 48):
        c.dots(INK, (x, 20 + b), (x + 1, 20 + b), (x, 21 + b), (x + 1, 21 + b))
        c.dots("#fff2a0", (x + 1, 20 + b), glow=1.0)
        c.dots(FUR[0], (x - 1, 18 + b), (x, 18 + b), (x + 1, 18 + b))
    c.dots("#ff8038", (45, 29 + b), (46, 30 + b), (47, 30 + b), (48, 30 + b), (49, 29 + b), glow=0.9)
    return c


def hunter(f: int) -> Canvas:
    """魔女狩り。つば広の帽子と長い外套で、松明を掲げる。"""
    c = Canvas(36, 46)
    b = abs(wave(f)) * 1.2
    step = wave(f) * 2.8
    c.tube([(13.5, 36), (13 + step, 42)], [2, 2], BARK, z=2)
    c.tube([(18, 36), (18.5 - step, 42)], [2, 2], BARK, z=-3)
    c.ball(14 + step, 43.4, 3, 1.7, IRON, z=3)
    c.ball(19.5 - step, 43.4, 3, 1.7, IRON, z=-2)
    c.skirt(15.5, 23 - b, 40 - b * 0.5, 5, 8.6, COAT, z=0, folds=2)
    c.skirt(17.4, 24 - b, 39 - b * 0.5, 1.2, 2.2, CLOTH[:3], z=8, bias=-0.15)
    c.tube([(10.4, 31 - b), (15, 32 - b), (20.8, 31 - b)], [1.2, 1.2, 1.2], BARK, z=9)
    c.ball(17.5, 31.6 - b, 1.5, 1.5, GOLD, z=12)
    # 襟、顔、帽子
    c.tube([(10.6, 23 - b), (16, 25 - b), (21, 23 - b)], [2, 2.4, 2], RED, z=5)
    c.ball(16.5, 17.4 - b, 6.2, 6, SKIN, z=3)
    c.tube([(10.4, 14 - b), (10.4, 20 - b)], [1.9, 1.2], BARK, z=5)
    c.dots(BARK[0], (18, 21 - b), (19, 21 - b), (20, 21 - b))
    for x in (17, 20):
        c.dots(INK, (x, 17 - b), (x, 18 - b))
    c.ball(15.8, 13 - b, 12.6, 2.8, HATTER, z=10, rz=3)
    c.skirt(15.8, 2.4 - b, 12.6 - b, 4.6, 6.2, HATTER, z=9)
    c.skirt(15.8, 9.4 - b, 11.8 - b, 5.9, 6.2, RED, z=10)
    c.shape([(16, 9 - b), (19, 9 - b), (19, 12 - b), (16, 12 - b)], GOLD, z=18, facing=(-0.3, -0.3, 0.6))
    # 松明
    c.tube([(20, 26.4 - b), (27, 28 - b)], [2.6, 2.6], COAT, z=8)
    c.tube([(29, 35 - b), (29.6, 17.6 - b)], [1.2, 1.4], BARK, z=11)
    c.ball(29, 28 - b, 2, 2, SKIN, z=13)
    c.tube([(27.8, 17 - b), (31.4, 17 - b)], [1.4, 1.4], IRON, z=13)
    flick = wave(f, 0.15) * 1.2
    c.tube([(29.6, 13.8 - b), (29.6 + flick, 8.4 - b), (28.8 + flick * 1.6, 3.8 - b)], [3.8, 2.7, 0.8], FIRE, z=13, glow=1.0, bias=0.12)
    return c


def zombie(f: int) -> Canvas:
    """倒れた魔女狩りのなれの果て。腕を突き出してよろめく。"""
    c = Canvas(36, 44)
    lean = wave(f) * 1.6
    for x, z in ((12.5 + lean, 2), (18.5 - lean, -3)):
        c.tube([(15, 34), (x, 40)], [2.2, 1.8], ROT, z=z)
        c.ball(x + 1, 41.4, 2.8, 1.6, ROT, z=z + 1)
    c.skirt(15, 22, 38, 4.6, 8, RAGS, z=0, lean=lean, folds=3)
    # 破れた裾
    for x in (8, 13, 18, 22):
        c.shape([(x - 2, 36), (x + 2, 36), (x, 41)], RAGS[1:3], z=5, facing=(0, 0.2, 1))
    c.tube([(12 + lean, 27), (15 + lean, 28), (18 + lean, 27)], [0.8, 0.8, 0.8], CREAM, z=8)
    c.tube([(12.4 + lean, 30), (15 + lean, 31), (17.6 + lean, 30)], [0.8, 0.8, 0.8], CREAM, z=8)
    c.tube([(18 + lean, 25), (25 + lean, 23 + lean * 0.4), (31 + lean, 24 + lean)], [2.3, 1.8, 1.5], ROT, z=2)
    c.tube([(12 + lean, 26), (20 + lean, 28), (27 + lean, 28.6 - lean)], [2.5, 1.9, 1.6], ROT, z=9)
    c.ball(15.5 + lean * 1.3, 15.5, 8.2, 7.6, ROT, z=4, bias=0.05)
    # つばの欠けた帽子
    c.ball(13.5 + lean * 1.2, 9.4, 9.6, 2.2, RAGS, z=10, rz=2, turn=-0.18)
    c.skirt(12.4 + lean, 2, 9.4, 3.6, 5.4, RAGS, z=9, lean=-1.5)
    hx = round(lean * 1.3)
    c.dots(INK, *[(x + hx, y) for x in (14, 15, 16) for y in (14, 15, 16)], *[(x + hx, y) for x in (20, 21) for y in (15, 16)])
    c.dots("#f4ff9a", (15 + hx, 15), (20 + hx, 15), glow=1.0)
    c.dots(ROT[0], *[(x + hx, 20) for x in range(15, 22)])
    c.dots("#fffbe0", (16 + hx, 20), (19 + hx, 20))
    c.dots("#c9566a", (11 + hx, 18), (12 + hx, 18), (11 + hx, 19))
    return c


def grass(f: int, kind: str, stage: int) -> Canvas:
    """魔法の草。育つと3つの灯りが実る。"""
    leaf, bulb = GRASS[kind]
    c = Canvas(24, 28)
    s = wave(f)
    if stage == 0:
        for x, tip, h in ((9, 6, 7), (12, 12, 9), (15, 18, 6)):
            c.tube([(x, 27), (tip + s * 0.6, 27 - h)], [1.2, 0.6], leaf, bias=0.1)
        c.ball(12 + s * 0.6, 17.4, 1.5, 1.6, bulb[:3], z=3, glow=0.8)
        return c
    for x, tip, h in ((10, 3, 9), (13, 21, 8), (9, 6, 5), (15, 18, 5)):
        c.tube([(x, 27), ((x + tip) / 2, 27 - h), (tip + s * 0.8, 27 - h * 0.8)], [1.5, 1.4, 0.6], leaf, z=2, bias=0.1)
    for x, tip, h, r in ((10, 5.5, 14, 2.6), (12, 12, 20, 3.2), (14, 18.5, 13, 2.6)):
        tip += s * (h / 16)
        c.tube([(x, 27), (x + (tip - x) * 0.35, 27 - h * 0.6), (tip, 27 - h)], [1.1, 0.9, 0.8], leaf, z=0)
        c.ball(tip, 26 - h, r, r * 1.15, bulb[:3], z=4, glow=0.95)
        c.dots(bulb[3], (tip - 1, 25 - h), glow=1.0)
    return c


def cauldron(f: int) -> Canvas:
    """魔女の大釜。"""
    c = Canvas(38, 36)
    for x in (9, 29):
        c.ball(x, 32.4, 2.4, 2.4, IRON, z=2)
    c.ball(19, 22, 15, 12.4, IRON, z=0)
    c.ball(19, 12.4, 14.4, 4.6, IRON[1:], z=11, rz=2)
    c.ball(19, 12, 11.8, 3.2, MINT, z=14, rz=1, glow=0.95, bias=-0.1)
    for i, x in enumerate((12, 18, 25)):
        q = (f / FRAMES + i * 0.37) % 1.0
        c.ball(x, 11.4 - q * 6, 2.6 * (1 - q * 0.6), 2.6 * (1 - q * 0.6), MINT, z=17, glow=0.95, bias=0.1)
    c.tube([(8, 20), (19, 24), (30, 20)], [1, 1, 1], GOLD, z=14)
    c.ball(19, 24.6, 2.2, 2.2, GOLD, z=15)
    return c


def candles(f: int) -> Canvas:
    c = Canvas(20, 22)
    for i, (x, h) in enumerate(((5, 7), (10, 12), (15, 5))):
        c.tube([(x, 19), (x, 20 - h)], [2.4, 2.1], CREAM, z=i)
        flick = wave(f, i * 0.31) * 0.6
        c.ball(x + flick * 0.5, 15.8 - h, 1.4, 2.5 + flick * 0.5, FIRE, z=4, glow=1.0, bias=0.2)
    return c


def shelf(_f: int) -> Canvas:
    """薬瓶と本の棚。"""
    c = Canvas(40, 44)
    front = (0.0, 0.0, 1.0)
    c.shape([(2, 5), (38, 5), (38, 43), (2, 43)], [BARK[0]], z=0, facing=front)
    for y in (5, 17, 29, 41):
        c.shape([(1, y - 1), (39, y - 1), (39, y + 2), (1, y + 2)], [BARK[2]], z=3, facing=front)
        c.shape([(1, y - 1), (39, y - 1), (39, y), (1, y)], [BARK[3]], z=4, facing=(0, -1, 0.6))
    for x in (1, 36):
        c.shape([(x, 3), (x + 3, 3), (x + 3, 44), (x, 44)], [BARK[1]], z=4, facing=front)
    spines = ["#97313c", "#613f98", "#2f7358", "#cf8a35", "#34608c", "#6b4a86"]
    for row, y in enumerate((17, 29, 41)):
        x, i = 5, row
        while x < 34:
            if (i * 7 + row * 3) % 5 == 0 and x < 30:
                ramp = [MINT, FIRE, GRASS["water"][1]][(i + row) % 3]
                c.ball(x + 2.5, y - 4, 2.6, 2.8, ramp, z=2, glow=0.7)
                c.tube([(x + 2.5, y - 7), (x + 2.5, y - 8.4)], [1, 1], CREAM, z=2)
                x += 6
            else:
                h = 7 + (i * 5 + row) % 3
                color = spines[(i * 5 + row * 2) % 6]
                c.shape([(x, y - 1 - h), (x + 3, y - 1 - h), (x + 3, y - 1), (x, y - 1)], [color], z=2, facing=front)
                c.dots("#ffd98a", (x + 1, y - h + 1))
                x += 3
            i += 1
    c.tube([(6, 3.4), (12, 2.6), (16, 4)], [1.8, 2.2, 1.6], LEAF, z=6, bias=0.1)
    c.tube([(30, 3), (35, 5), (37, 12), (36, 17)], [1.8, 1.6, 1.2, 0.8], LEAF, z=6, bias=0.1)
    return c


def crystal(_f: int) -> Canvas:
    ramp = ["#5b3aa0", "#8a63d8", "#b99aff", "#eee0ff"]
    c = Canvas(30, 32)
    for x, tip, top, w, z in ((9, 4, 14, 3.4, 0), (21, 26, 11, 3.6, 1), (15, 14, 2, 5, 3)):
        c.shape([(x - w, 30), (tip - w * 0.8, top + 5), (tip, top), (x + 0.4, 30)], ramp, z=z, facing=(-0.7, -0.4, 0.5), glow=0.35)
        c.shape([(x, 30), (tip, top), (tip + w * 0.8, top + 5), (x + w, 30)], ramp, z=z, facing=(0.8, 0.3, 0.5), glow=0.35)
    return c


def lantern(f: int) -> Canvas:
    """門に立つ石灯籠。"""
    stone = ["#2c2a44", "#474862", "#6d7086", "#9ea4ab"]
    c = Canvas(20, 38)
    c.tube([(10, 36), (10, 20)], [3.6, 2.8], stone, z=0)
    c.ball(10, 35.4, 6, 2.2, stone, z=2)
    c.ball(10, 13.5, 6, 6, stone, z=0)
    c.ball(10, 13.5, 3.7, 4.2, FIRE, z=5, glow=0.95, bias=0.1 + wave(f) * 0.05)
    c.shape([(1, 9), (10, 1), (19, 9), (17, 11), (3, 11)], stone, z=9, facing=(-0.2, -0.6, 0.7))
    return c


DRAWN = {
    "witch": witch,
    "imp_leaf": lambda f: imp(f, "leaf"),
    "imp_fire": lambda f: imp(f, "fire"),
    "imp_water": lambda f: imp(f, "water"),
    "stag": stag,
    "lion": lion,
    "hunter": hunter,
    "zombie": zombie,
    "grass_leaf": lambda f: grass(f, "leaf", 1),
    "grass_fire": lambda f: grass(f, "fire", 1),
    "grass_water": lambda f: grass(f, "water", 1),
    "sprout_leaf": lambda f: grass(f, "leaf", 0),
    "cauldron": cauldron,
    "candles": candles,
    "shelf": shelf,
    "crystal": crystal,
    "lantern": lantern,
}


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    cells, x, y, tallest = [], 0, 0, 0
    # 高い順に詰めると隙間が減る
    drawn = {name: [draw(f) for f in range(FRAMES)] for name, draw in DRAWN.items()}
    for name, frames in sorted(drawn.items(), key=lambda item: -item[1][0].height):
        width, height = frames[0].width, frames[0].height
        if x + width * FRAMES > SHEET_WIDTH:
            x, y, tallest = 0, y + tallest, 0
        cells.append((name, x, y, width, height))
        x += width * FRAMES
        tallest = max(tallest, height)
    size = (SHEET_WIDTH, y + tallest)
    sheets = [Image.new("RGBA", size), Image.new("RGB", size, (128, 128, 255)), Image.new("RGB", size)]
    table = {}
    for name, left, top, width, height in cells:
        table[name] = [left, top, width, height]
        for f, canvas in enumerate(drawn[name]):
            for sheet, image in zip(sheets, canvas.finish()):
                sheet.paste(image, (left + f * width, top))
    for sheet, suffix in zip(sheets, ("", "_normal", "_glow")):
        sheet.save(OUT / f"creatures{suffix}.png")
    (OUT / "creatures.json").write_text(json.dumps({"frames": FRAMES, "cells": table}, indent=1) + "\n")


if __name__ == "__main__":
    main()
