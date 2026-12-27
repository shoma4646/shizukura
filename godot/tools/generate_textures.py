"""教室の試作で使うドット絵テクスチャを生成する。

解像度は全素材で1m=32pxに揃える。素材ごとに密度を変えると、
同じ世界の絵に見えなくなるため。

使い方: python3 tools/generate_textures.py （Pillowが必要）
"""

import random
from pathlib import Path

from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parent.parent / "assets" / "textures"

# 色は暗い側を青紫、明るい側を黄土へずらした階調で持つ
WOOD = ["#2a1c26", "#3d2830", "#553638", "#6f4a40", "#8a6249", "#a57d58"]
DESK = ["#4a2f30", "#6b4538", "#8f6244", "#b38355", "#cfa46c", "#e2c389"]
PLASTER = ["#3f4650", "#566063", "#6e7a74", "#87927f", "#a0a78c", "#b8b99b"]
STEEL = ["#232a38", "#36414f", "#4f5f69", "#6f8285", "#95a6a0", "#c0cbbb"]
EARTH = ["#14111c", "#1f1924", "#2d232c", "#3d2f34", "#50403d", "#6a5648"]
BOARD = ["#13282a", "#1a3834", "#22473e", "#2e5a4a"]
CHALK = "#c9d6c4"


def rgb(value: str) -> tuple[int, int, int]:
    return tuple(int(value[i : i + 2], 16) for i in (1, 3, 5))


def new(width: int, height: int, color: str | None = None) -> Image.Image:
    fill = (*rgb(color), 255) if color else (0, 0, 0, 0)
    return Image.new("RGBA", (width, height), fill)


def put(image: Image.Image, x: int, y: int, color: str, wrap: bool = True) -> None:
    """1ドット置く。wrapが真なら端をまたいで敷き詰められるようにする。"""
    if wrap:
        x, y = x % image.width, y % image.height
    if 0 <= x < image.width and 0 <= y < image.height:
        image.putpixel((x, y), (*rgb(color), 255))


def planks(
    size: int, board: int, ramp: list[str], rng: random.Random, vertical: bool = False
) -> Image.Image:
    """板張り。板ごとに明るさと継ぎ目の位置を変える。"""
    image = new(size, size, ramp[2])

    def dot(along: int, across: int, color: str) -> None:
        put(image, across if vertical else along, along if vertical else across, color)

    for row in range(size // board):
        top = row * board
        joint = rng.randrange(size)
        shades = [rng.choice([2, 2, 3, 3, 4]) for _ in range(2)]
        for along in range(size):
            tone = shades[0 if (along - joint) % size < size // 2 else 1]
            for across in range(board):
                level = tone
                if across == 0:
                    level = min(tone + 1, 5)
                elif across == board - 1:
                    level = 0
                elif across == board - 2:
                    level = tone - 1
                dot(along, top + across, ramp[level])
        for _ in range(board // 2 + 1):
            start, across = rng.randrange(size), rng.randrange(2, board - 1)
            tone = rng.choice([1, 2, 4])
            for step in range(rng.randrange(6, 20)):
                dot(start + step, top + across, ramp[tone])
        for seam in (joint, joint + size // 2):
            for across in range(board):
                dot(seam, top + across, ramp[0])
            dot(seam + 2, top + 2, ramp[0])
            dot(seam - 2, top + 2, ramp[0])
    return image


def plaster(rng: random.Random) -> Image.Image:
    """染みとひびのある漆喰壁。"""
    image = new(64, 64, PLASTER[3])
    for _ in range(26):
        cx, cy, radius = rng.randrange(64), rng.randrange(64), rng.randrange(3, 9)
        color = PLASTER[rng.choice([2, 4, 4, 3])]
        for dy in range(-radius, radius + 1):
            for dx in range(-radius, radius + 1):
                distance = dx * dx + dy * dy * 1.6
                edge = distance > (radius - 2) ** 2
                if distance <= radius**2 and not (edge and (dx + dy) % 2):
                    put(image, cx + dx, cy + dy, color)
    for _ in range(5):
        x, y = rng.randrange(64), rng.randrange(64)
        for _ in range(rng.randrange(8, 22)):
            put(image, x, y, PLASTER[1])
            put(image, x + 1, y, PLASTER[4])
            x += rng.choice([-1, 0, 1])
            y += 1
    for _ in range(40):
        put(image, rng.randrange(64), rng.randrange(64), PLASTER[rng.choice([1, 5])])
    return image


def earth(rng: random.Random) -> Image.Image:
    """部屋の外側の土。石を混ぜる。"""
    image = new(64, 64, EARTH[1])
    for _ in range(420):
        x, y = rng.randrange(64), rng.randrange(64)
        for dx in range(rng.randrange(1, 4)):
            put(image, x + dx, y, EARTH[rng.choice([0, 2, 2, 3])])
    for _ in range(16):
        cx, cy = rng.randrange(64), rng.randrange(64)
        width, height = rng.randrange(3, 7), rng.randrange(2, 5)
        for dy in range(-height, height + 1):
            for dx in range(-width, width + 1):
                if (dx / width) ** 2 + (dy / height) ** 2 <= 1:
                    shade = 5 if dy < -height * 0.4 else 4 if dy < height * 0.3 else 2
                    put(image, cx + dx, cy + dy, EARTH[shade])
    return image


def metal(rng: random.Random) -> Image.Image:
    image = new(32, 32, STEEL[2])
    for _ in range(50):
        put(image, rng.randrange(32), rng.randrange(32), STEEL[rng.choice([1, 3])])
    return image


def blackboard(rng: random.Random) -> Image.Image:
    """落書きの残った黒板（2.75m x 1.25m）。"""
    image = new(88, 40, WOOD[3])
    draw = ImageDraw.Draw(image)
    draw.rectangle((0, 0, 87, 1), fill=WOOD[5])
    draw.rectangle((0, 38, 87, 39), fill=WOOD[1])
    draw.rectangle((2, 2, 85, 35), fill=BOARD[1])
    draw.line((2, 2, 85, 2), fill=BOARD[0])
    for _ in range(34):
        x, y = rng.randrange(3, 76), rng.randrange(4, 34)
        draw.line((x, y, x + rng.randrange(4, 10), y - 1), fill=BOARD[2])
    for _ in range(9):
        x, y = rng.randrange(30, 72), rng.randrange(8, 30)
        draw.line((x, y, x + 8, y - 2), fill=BOARD[3])
    # 相合傘
    draw.line((16, 9, 8, 17), fill=CHALK)
    draw.line((16, 9, 24, 17), fill=CHALK)
    draw.line((8, 17, 24, 17), fill=CHALK)
    draw.line((16, 9, 16, 30), fill=CHALK)
    for y in (20, 23, 26):
        draw.line((11, y, 13, y), fill=CHALK)
        draw.line((19, y, 21, y + 1), fill=CHALK)
    # 幽霊の落書き
    draw.arc((58, 9, 74, 27), 180, 360, fill=CHALK)
    draw.line((58, 18, 58, 30), fill=CHALK)
    draw.line((74, 18, 74, 30), fill=CHALK)
    for x in range(58, 74, 4):
        draw.line((x, 30, x + 2, 27), fill=CHALK)
        draw.line((x + 2, 27, x + 4, 30), fill=CHALK)
    draw.rectangle((62, 17, 63, 19), fill=CHALK)
    draw.rectangle((69, 17, 70, 19), fill=CHALK)
    draw.rectangle((65, 22, 67, 24), fill=CHALK)
    # 粉受けとチョーク
    draw.rectangle((2, 36, 85, 37), fill=WOOD[4])
    draw.rectangle((34, 36, 38, 36), fill="#f0ead2")
    draw.rectangle((44, 36, 46, 36), fill="#e2a0a0")
    return image


def window_frame() -> Image.Image:
    """窓枠（1.25m x 1.25m）。ガラス部分は透明にし、月明かりを通す。"""
    image = new(40, 40)
    draw = ImageDraw.Draw(image)
    draw.rectangle((0, 0, 39, 39), outline=WOOD[3], width=3)
    draw.line((0, 0, 39, 0), fill=WOOD[5])
    draw.line((0, 39, 39, 39), fill=WOOD[1])
    draw.rectangle((18, 3, 21, 36), fill=WOOD[3])
    draw.line((18, 3, 18, 36), fill=WOOD[5])
    draw.line((21, 3, 21, 36), fill=WOOD[1])
    draw.rectangle((3, 18, 36, 20), fill=WOOD[3])
    draw.line((3, 18, 36, 18), fill=WOOD[5])
    # 割れ残ったガラス
    draw.polygon(((22, 36), (30, 36), (22, 27)), fill="#5b86a8")
    draw.line((22, 27, 30, 36), fill="#a9d3e6")
    return image


def door() -> Image.Image:
    """引き戸（1.25m x 2m）。"""
    image = new(40, 64, WOOD[3])
    draw = ImageDraw.Draw(image)
    draw.rectangle((0, 0, 39, 63), outline=WOOD[1], width=2)
    draw.line((2, 2, 37, 2), fill=WOOD[5])
    draw.line((2, 2, 2, 61), fill=WOOD[4])
    draw.rectangle((7, 8, 32, 30), fill="#101a2c", outline=WOOD[1])
    draw.line((20, 8, 20, 30), fill=WOOD[1])
    draw.line((10, 24, 17, 12), fill="#2b4560")
    draw.line((24, 26, 30, 15), fill="#2b4560")
    draw.rectangle((7, 36, 32, 57), outline=WOOD[1])
    draw.line((8, 57, 32, 57), fill=WOOD[5])
    for x in (13, 19, 26):
        draw.line((x, 38, x, 55), fill=WOOD[2])
    draw.rectangle((34, 32, 35, 38), fill=STEEL[4])
    draw.line((35, 32, 35, 38), fill=STEEL[1])
    return image


def locker() -> Image.Image:
    """掃除用具入れ（0.75m x 1.75m）。"""
    image = new(24, 56, STEEL[3])
    draw = ImageDraw.Draw(image)
    draw.rectangle((0, 0, 23, 55), outline=STEEL[1])
    draw.line((1, 1, 22, 1), fill=STEEL[5])
    draw.line((1, 1, 1, 54), fill=STEEL[4])
    for y in range(7, 17, 3):
        draw.line((6, y, 17, y), fill=STEEL[0])
        draw.line((6, y + 1, 17, y + 1), fill=STEEL[4])
    draw.rectangle((18, 27, 19, 32), fill=STEEL[0])
    draw.line((18, 27, 18, 32), fill=STEEL[5])
    for x, y in ((3, 50), (4, 51), (5, 52), (15, 53), (16, 52), (20, 44), (21, 45)):
        put(image, x, y, "#7a4a38")
        put(image, x, y + 1, "#5a3432")
    return image


def exit_sign() -> Image.Image:
    """非常口の誘導灯（0.75m x 0.375m）。"""
    image = new(24, 12, "#1f7a55")
    draw = ImageDraw.Draw(image)
    draw.rectangle((0, 0, 23, 11), outline="#0f3a30")
    draw.rectangle((14, 2, 20, 9), fill="#d9ffe6")
    white = "#d9ffe6"
    draw.rectangle((8, 2, 9, 3), fill=white)
    draw.line((7, 4, 11, 4), fill=white)
    draw.line((8, 5, 9, 6), fill=white)
    draw.line((6, 9, 8, 7), fill=white)
    draw.line((10, 7, 11, 9), fill=white)
    draw.line((5, 6, 6, 5), fill=white)
    return image


def clock() -> Image.Image:
    """4時44分で止まった時計。"""
    image = new(16, 16)
    draw = ImageDraw.Draw(image)
    draw.ellipse((0, 0, 15, 15), fill="#d8d2b4", outline=WOOD[1])
    draw.arc((1, 1, 14, 14), 30, 200, fill="#a39c86")
    for x, y in ((7, 2), (13, 7), (7, 13), (2, 7)):
        put(image, x, y, WOOD[0])
    draw.line((7, 8, 10, 10), fill=WOOD[0])
    draw.line((7, 8, 3, 9), fill="#8a2f3a")
    return image


def poster() -> Image.Image:
    """端のめくれた掲示物。"""
    image = new(18, 24, "#cbbf98")
    draw = ImageDraw.Draw(image)
    draw.rectangle((2, 2, 15, 9), fill="#8a4a4a")
    draw.ellipse((6, 3, 11, 8), fill="#d9a066")
    for y in range(12, 21, 2):
        draw.line((3, y, 14 - y % 5, y), fill="#7c7466")
    draw.line((0, 23, 17, 23), fill="#8f8468")
    for x, y in ((17, 23), (16, 23), (17, 22), (0, 0)):
        image.putpixel((x, y), (0, 0, 0, 0))
    return image


def paper() -> Image.Image:
    image = new(10, 8, "#c9c3a8")
    draw = ImageDraw.Draw(image)
    for y in (2, 4):
        draw.line((2, y, 7, y), fill="#8f8a7a")
    draw.line((0, 7, 9, 7), fill="#8f8a78")
    image.putpixel((9, 0), (0, 0, 0, 0))
    return image


def beam() -> Image.Image:
    """窓から差す月明かりの筋。下と左右に向けて薄くする。"""
    image = Image.new("RGBA", (32, 64))
    for y in range(64):
        for x in range(32):
            side = min(x, 31 - x) / 8
            alpha = min(side, 1.0) * (1 - y / 63) ** 1.4
            image.putpixel((x, y), (255, 255, 255, int(alpha * 255)))
    return image


def soft_circle(size: int) -> Image.Image:
    image = Image.new("RGBA", (size, size))
    center = (size - 1) / 2
    for y in range(size):
        for x in range(size):
            distance = ((x - center) ** 2 + (y - center) ** 2) ** 0.5 / (size / 2)
            alpha = max(0.0, 1 - distance) ** 1.5
            image.putpixel((x, y), (255, 255, 255, int(alpha * 255)))
    return image


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    rng = random.Random(444)
    textures = {
        "floor_wood": planks(64, 8, WOOD, rng),
        "wainscot": planks(32, 8, WOOD, rng, vertical=True),
        "desk_wood": planks(32, 16, DESK, rng),
        "plaster": plaster(rng),
        "earth": earth(rng),
        "metal": metal(rng),
        "blackboard": blackboard(rng),
        "window_frame": window_frame(),
        "door": door(),
        "locker": locker(),
        "exit_sign": exit_sign(),
        "clock": clock(),
        "poster": poster(),
        "paper": paper(),
        "beam": beam(),
        "soft_circle": soft_circle(32),
    }
    for name, image in textures.items():
        image.save(OUT / f"{name}.png")


if __name__ == "__main__":
    main()
