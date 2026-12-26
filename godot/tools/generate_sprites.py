"""学生と幽霊のスプライトシートを生成する。

テクスチャと同じく1m=32pxで描く。1コマは40x56px、横に4コマ並べる。
行の並びはscripts/student.gdとscripts/ghost.gdの行番号と対応する。

使い方: python3 tools/generate_sprites.py （Pillowが必要）
"""

import math
from pathlib import Path

from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parent.parent / "assets" / "sprites"
WIDTH, HEIGHT, FRAMES = 40, 56, 4
CENTER = 20

HAIR = ["#1f1626", "#35232e", "#523538", "#7a5246"]
SKIN = ["#a8605a", "#d48f74", "#f0bd94", "#fbdcb4"]
JACKET = ["#1c2140", "#2b3560", "#3e4f86", "#6079ac"]
PANTS = ["#1d1b2c", "#2c2b42", "#40425c"]
SHOE = ["#5e2b34", "#a8483f", "#e8dcc0"]
LAMP = ["#30303c", "#6c7078", "#ffe9a0"]
OUTLINE = "#150f1c"

VEIL = ["#4f6f9c", "#7fa6c8", "#b4d7e4", "#ecfaf6"]
GHOST_HAIR = ["#0f1226", "#1c2342", "#33416a"]
GHOST_SKIN = ["#8fb4cc", "#c6e0e6", "#eefaf4"]


def rgb(value: str) -> tuple[int, int, int, int]:
    return (*(int(value[i : i + 2], 16) for i in (1, 3, 5)), 255)


class Canvas:
    def __init__(self) -> None:
        self.image = Image.new("RGBA", (WIDTH, HEIGHT))
        self.draw = ImageDraw.Draw(self.image)

    def rect(self, x0: int, y0: int, x1: int, y1: int, color: str) -> None:
        self.draw.rectangle((x0, y0, x1, y1), fill=rgb(color))

    def dots(self, color: str, *points: tuple[int, int]) -> None:
        for point in points:
            self.draw.point(point, fill=rgb(color))

    def rows(self, top: int, spans: list[tuple[int, int]], color: str) -> None:
        """行ごとの左右端を指定して塗る。輪郭を1ドット単位で決めるため。"""
        for offset, (left, right) in enumerate(spans):
            self.draw.line((left, top + offset, right, top + offset), fill=rgb(color))

    def outlined(self, color: str = OUTLINE, bottom: int = HEIGHT) -> Image.Image:
        """塗った領域の外側に1ドットの輪郭を足す。bottomより下には足さない。"""
        alpha = self.image.getchannel("A")
        result = Image.new("RGBA", self.image.size)
        for y in range(bottom):
            for x in range(WIDTH):
                if alpha.getpixel((x, y)):
                    continue
                around = ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1))
                if any(
                    0 <= nx < WIDTH and 0 <= ny < HEIGHT and alpha.getpixel((nx, ny))
                    for nx, ny in around
                ):
                    result.putpixel((x, y), rgb(color))
        result.alpha_composite(self.image)
        return result


def head(c: Canvas, y: int, facing: str, scared: bool = False) -> None:
    """頭。yは頭頂の位置。"""
    x = CENTER
    skull = [(x - 5, x + 4), (x - 7, x + 6), (x - 8, x + 7), (x - 9, x + 8)]
    skull += [(x - 9, x + 8)] * 8 + [(x - 8, x + 7)] * 3 + [(x - 6, x + 5)]
    c.rows(y, skull, HAIR[1])
    # 光は左上から当てる
    c.rows(y + 1, [(x - 5, x + 1), (x - 6, x + 2), (x - 6, x)], HAIR[2])
    c.dots(HAIR[3], (x - 4, y + 2), (x - 3, y + 2), (x - 2, y + 2), (x - 5, y + 3))
    c.dots(HAIR[1], (x - 1, y - 1), (x, y - 1), (x + 1, y - 2))
    if facing == "up":
        c.rows(y + 10, [(x - 8, x + 7), (x - 7, x + 6), (x - 7, x + 6)], HAIR[0])
        c.dots(HAIR[2], (x - 5, y + 6), (x - 4, y + 7), (x + 2, y + 6), (x + 3, y + 7))
        c.rect(x - 3, y + 16, x + 2, y + 16, SKIN[1])
        return
    if facing == "down":
        c.rows(y + 7, [(x - 7, x + 6)] * 7 + [(x - 6, x + 5), (x - 4, x + 3)], SKIN[2])
        c.rows(y + 12, [(x + 4, x + 6), (x + 3, x + 6), (x + 1, x + 5)], SKIN[1])
        c.dots(SKIN[3], (x - 5, y + 11), (x - 4, y + 11), (x - 5, y + 12))
        # 前髪は束ごとに長さを変える
        for left, length in ((-8, 6), (-6, 3), (-4, 4), (-2, 2), (0, 3), (2, 4), (5, 6)):
            c.rect(x + left, y + 5, x + left + 1, y + 4 + length, HAIR[1])
        c.rect(x - 7, y + 5, x + 5, y + 6, HAIR[1])
        c.dots(HAIR[2], (x - 4, y + 6), (x - 3, y + 7), (x + 1, y + 6))
        eyes = (x - 5, x + 3)
        mouth = (x - 1, x)
    else:
        c.rows(y + 7, [(x - 9, x + 1)] * 7 + [(x - 8, x), (x - 6, x - 1)], SKIN[2])
        c.dots(SKIN[2], (x - 10, y + 11))
        c.rows(y + 12, [(x - 1, x + 1), (x - 2, x + 1), (x - 3, x)], SKIN[1])
        for left, length in ((-9, 4), (-7, 2), (-5, 4), (-3, 3), (-1, 5), (1, 8)):
            c.rect(x + left, y + 5, x + left + 1, y + 4 + length, HAIR[1])
        c.rect(x - 8, y + 5, x + 2, y + 6, HAIR[1])
        c.rect(x + 2, y + 10, x + 3, y + 11, SKIN[1])
        eyes = (x - 7,)
        mouth = (x - 7, x - 6)
    for eye in eyes:
        if scared:
            c.rect(eye - 1, y + 9, eye + 1, y + 12, "#ffffff")
            c.rect(eye, y + 10, eye, y + 11, OUTLINE)
        else:
            c.rect(eye, y + 9, eye + 1, y + 12, OUTLINE)
            c.dots("#ffffff", (eye, y + 9))
            c.dots("#7a5246", (eye, y + 12))
    if scared:
        c.rect(mouth[0] - 1, y + 13, mouth[1] + 1, y + 15, "#6a2433")
        c.rect(mouth[0], y + 15, mouth[1], y + 15, "#d8786e")
        c.dots("#9fd8f0", (x + 7, y + 6), (x + 7, y + 7), (x + 8, y + 7))
    else:
        c.rect(mouth[0], y + 14, mouth[1], y + 14, SKIN[0])


def student(facing: str, frame: int) -> Image.Image:
    c = Canvas()
    swing = (1, 0, -1, 0)[frame]
    bob = 1 if frame % 2 else 0
    ground = HEIGHT - 2
    top = 8 - bob
    body = top + 17
    x = CENTER
    # 脚は胴より先に描き、付け根を上着で隠す
    if facing == "side":
        reach = swing * 4
        legs = ((-reach, PANTS[0], abs(swing)), (reach, PANTS[1], 0))
        for offset, color, lift in legs:
            for row in range(body + 12, ground - 1 - lift):
                ratio = (row - body - 12) / (ground - body - 14)
                left = x - 3 + round(offset * ratio)
                c.rect(left, row, left + 4, row, color)
            foot = x - 3 + offset
            c.rect(foot - 2, ground - 2 - lift, foot + 4, ground - 1 - lift, SHOE[1])
            c.rect(foot - 2, ground - lift, foot + 4, ground - lift, SHOE[2])
    else:
        for side, left in ((1, x - 6), (-1, x + 1)):
            lift = 2 if swing == side else 0
            c.rect(left, body + 11, left + 4, ground - 3 - lift, PANTS[1])
            c.rect(left, body + 11, left, ground - 3 - lift, PANTS[2])
            c.rect(left - 1, ground - 2 - lift, left + 4, ground - 1 - lift, SHOE[1])
            c.rect(left - 1, ground - lift, left + 4, ground - lift, SHOE[2])
    if facing == "side":
        c.rows(body, [(x - 4, x + 3)] + [(x - 5, x + 4)] * 13, JACKET[1])
        c.rect(x - 5, body + 1, x - 4, body + 11, JACKET[2])
        c.rect(x + 3, body + 2, x + 4, body + 13, JACKET[0])
        c.rect(x - 5, body + 13, x + 4, body + 13, JACKET[0])
        # 前に構えた腕と懐中電灯
        c.rows(body + 4, [(x - 2, x + 2)] * 2 + [(x - 6, x + 1)] * 3, JACKET[2])
        c.rect(x - 6, body + 8, x, body + 8, JACKET[0])
        c.rect(x - 9, body + 5, x - 7, body + 8, SKIN[2])
        c.rect(x - 13, body + 6, x - 9, body + 7, LAMP[1])
        c.rect(x - 15, body + 5, x - 14, body + 8, LAMP[0])
        c.rect(x - 16, body + 5, x - 16, body + 8, LAMP[2])
    else:
        c.rows(body, [(x - 6, x + 5)] + [(x - 7, x + 6)] * 13, JACKET[1])
        c.rect(x - 7, body + 1, x - 5, body + 12, JACKET[2])
        c.rect(x + 5, body + 2, x + 6, body + 13, JACKET[0])
        c.rect(x - 7, body + 13, x + 6, body + 13, JACKET[0])
        arm = swing
        c.rect(x - 10, body + 2, x - 8, body + 9 + arm, JACKET[2])
        c.rect(x - 10, body + 10 + arm, x - 8, body + 12 + arm, SKIN[2])
        c.dots(JACKET[3], (x - 9, body + 2), (x - 6, body + 2), (x - 7, body + 1))
        if facing == "down":
            c.rect(x - 2, body, x + 1, body + 3, "#d8d6cc")
            c.dots("#a8483f", (x - 1, body + 1), (x, body + 1), (x, body + 2))
            c.rect(x, body + 4, x, body + 12, JACKET[0])
            c.dots("#e0b860", (x - 1, body + 6), (x - 1, body + 9))
            c.rect(x + 7, body + 2, x + 9, body + 6, JACKET[1])
            c.rect(x + 5, body + 6, x + 9, body + 8, SKIN[2])
            c.rect(x + 5, body + 9, x + 8, body + 12, LAMP[0])
            c.rect(x + 5, body + 12, x + 8, body + 13, LAMP[2])
        else:
            c.rect(x + 7, body + 2, x + 9, body + 8, JACKET[0])
            # 通学リュック
            c.rect(x - 5, body + 1, x + 4, body + 11, "#7a3a3c")
            c.rect(x - 5, body + 1, x - 4, body + 10, "#a8564a")
            c.rect(x - 3, body + 6, x + 2, body + 9, "#5e2b34")
            c.dots("#e0b860", (x - 1, body + 6), (x, body + 6))
    head(c, top, facing)
    return c.outlined()


def student_scared(frame: int) -> Image.Image:
    """両手を上げてすくむ。左右に1ドット震える。"""
    c = Canvas()
    ground = HEIGHT - 2
    top = 10
    body = top + 17
    x = CENTER
    for left in (x - 6, x + 1):
        c.rect(left, body + 11, left + 4, ground - 3, PANTS[1])
        c.rect(left, ground - 2, left + 4, ground - 1, SHOE[1])
        c.rect(left, ground, left + 4, ground, SHOE[2])
    c.rows(body, [(x - 6, x + 5)] + [(x - 7, x + 6)] * 12, JACKET[1])
    c.rect(x - 7, body + 1, x - 5, body + 11, JACKET[2])
    c.rect(x + 5, body + 2, x + 6, body + 12, JACKET[0])
    c.rect(x - 2, body, x + 1, body + 3, "#d8d6cc")
    c.rect(x, body + 4, x, body + 12, JACKET[0])
    for left, shade in ((x - 13, JACKET[2]), (x + 10, JACKET[1])):
        c.rect(left, body - 6, left + 2, body + 4, shade)
        c.rect(left, body - 10, left + 2, body - 7, SKIN[2])
    c.rect(x - 11, body + 2, x - 7, body + 4, JACKET[2])
    c.rect(x + 6, body + 2, x + 11, body + 4, JACKET[1])
    head(c, top, "down", scared=True)
    image = c.outlined()
    shifted = Image.new("RGBA", image.size)
    shifted.paste(image, ((0, 1, 0, -1)[frame], 0))
    return shifted


def ghost(frame: int, scaring: bool) -> Image.Image:
    """長い黒髪の浮遊霊。裾はディザで透かす。"""
    c = Canvas()
    phase = frame / FRAMES * math.tau
    x = CENTER
    top = 5
    # 裾へ行くほど揺れを大きくする
    for row in range(22, 52):
        depth = (row - 22) / 30
        sway = round(math.sin(phase + depth * 4) * 3 * depth)
        half = round(6 + depth * 5 - max(0, depth - 0.7) * 18)
        if half < 1:
            continue
        for column in range(-half, half + 1):
            fade = depth > 0.62 and (column + row) % 2 == 0
            if fade or (depth > 0.84 and (column + row * 2) % 3):
                continue
            fold = math.sin(column * 0.9 + depth * 3 + phase)
            level = 3 if column < -half * 0.3 else 2 if fold > -0.3 else 1
            if column > half * 0.6:
                level = 0 if fold < 0 else 1
            c.dots(VEIL[level], (x + column + sway, row))
    # 後ろ髪
    hair = [(x - 5, x + 4), (x - 7, x + 6), (x - 8, x + 7)] + [(x - 9, x + 8)] * 14
    c.rows(top, hair, GHOST_HAIR[1])
    for index, column in enumerate(range(-9, 9, 2)):
        length = (15, 12, 7, 0, 0, 0, 6, 11, 16)[index]
        drift = round(math.sin(phase + index) * 1)
        if length:
            shade = GHOST_HAIR[index % 2]
            c.rect(x + column, top + 16, x + column + 1, top + 16 + length // 2, shade)
            low = top + 17 + length // 2
            c.rect(x + column + drift, low, x + column + drift + 1, top + 17 + length, shade)
    # 顔
    c.rows(top + 6, [(x - 5, x + 4)] * 7 + [(x - 4, x + 3), (x - 3, x + 2)], GHOST_SKIN[1])
    c.rect(x - 5, top + 9, x - 4, top + 11, GHOST_SKIN[2])
    c.rect(x + 3, top + 10, x + 4, top + 12, GHOST_SKIN[0])
    c.rows(top + 5, [(x - 6, x + 5), (x - 6, x - 3), (x - 6, x - 4)], GHOST_HAIR[1])
    c.rect(x + 1, top + 5, x + 5, top + 10, GHOST_HAIR[1])
    c.rect(x + 2, top + 11, x + 4, top + 12, GHOST_HAIR[0])
    c.rows(top + 1, [(x - 4, x + 1), (x - 6, x + 2), (x - 6, x - 2)], GHOST_HAIR[2])
    c.dots("#6f8fc0", (x - 4, top + 2), (x - 3, top + 2), (x - 5, top + 3))
    c.rect(x - 4, top + 8, x - 2, top + 11, GHOST_HAIR[0])
    c.dots("#8ff4ff", (x - 3, top + 9), (x - 3, top + 10))
    if scaring:
        c.rect(x - 2, top + 12, x, top + 14, "#301a3c")
        c.dots("#8ff4ff", (x + 3, top + 9), (x + 3, top + 10))
    else:
        c.rect(x - 1, top + 13, x, top + 13, "#5f7fa4")
    # 袖。脅かすときは持ち上げる
    lift = -5 if scaring else round(math.sin(phase) * 1)
    for direction in (-1, 1):
        base = x + direction * 8 - (1 if direction > 0 else 0)
        shade = VEIL[3] if direction < 0 else VEIL[1]
        for step in range(6):
            row = 27 + lift + step // 2
            left = base + direction * step
            c.rect(left - 1, row, left + 1, row + 4 + step // 2, shade)
        tip = base + direction * 6
        c.rect(tip - 1, 30 + lift, tip + 1, 34 + lift, GHOST_SKIN[1])
        c.dots(GHOST_SKIN[1], (tip - 1, 35 + lift), (tip + 1, 35 + lift))
        c.rect(base - 2, 33 + lift, base + 2, 35 + lift, VEIL[1])
    return c.outlined("#2c4674", bottom=40)


def sheet(name: str, rows: list[list[Image.Image]]) -> None:
    image = Image.new("RGBA", (WIDTH * FRAMES, HEIGHT * len(rows)))
    for y, row in enumerate(rows):
        for x, frame in enumerate(row):
            image.paste(frame, (x * WIDTH, y * HEIGHT))
    image.save(OUT / f"{name}.png")


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    frames = range(FRAMES)
    walks = [[student(facing, f) for f in frames] for facing in ("down", "side", "up")]
    sheet("student", [*walks, [student_scared(f) for f in frames]])
    sheet("ghost", [[ghost(f, scaring) for f in frames] for scaring in (False, True)])


if __name__ == "__main__":
    main()
