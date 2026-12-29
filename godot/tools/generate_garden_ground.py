"""魔女の地下庭園の地面を生成する。

assets/garden/map.jsonのマス目から、1ドットごとの色、高さ、光を描く。
高さの画像はGodot側で立体に起こすので、掘った道の角や石畳の凹凸も
この絵で決まる。1マス=24px、遊ぶ範囲の外側に飾りの余白が付く。

使い方: python3 tools/generate_garden_ground.py （Pillowとnumpyが必要）
"""

import json
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = Path(__file__).resolve().parent.parent / "assets" / "garden"
TILE = 24
SOIL_HEIGHT = 15
MATERIAL_SOIL, MATERIAL_STONE, MATERIAL_WOOD = 0, 1, 2

SOIL = ["#241b2e", "#30233b", "#3d2c48", "#4b3754", "#5b4562"]
MOSS = ["#234a47", "#2f6a56", "#4b8f62", "#82bd6f"]
PATH = ["#4f3a46", "#70504e", "#936e58", "#b58d66", "#d2ad7c"]
STONE = ["#2b2a44", "#40405c", "#585b75", "#757a8d", "#989ea6"]
FLAG = ["#4a4560", "#645f78", "#7d7a90", "#9896a6", "#b4b3ba"]
WOOD = ["#2b1c2b", "#432d38", "#5f4245", "#7f5d52", "#a07c63"]
ROCK = ["#3c3850", "#565370", "#74728a", "#9795a4", "#bcbabd"]
GEM = {
    "*": ["#3fbf9a", "#a8ffd8", "#eafff4"],
    "F": ["#c8622e", "#ffb066", "#fff0d0"],
    "W": ["#3a78d0", "#9accff", "#eaf6ff"],
}


def rgb(value: str) -> tuple[int, int, int]:
    return tuple(int(value[i : i + 2], 16) for i in (1, 3, 5))


class Ground:
    def __init__(self, rows: list[str], margin: list[int]) -> None:
        self.rows = rows
        # 遊ぶ範囲の外側に足す、飾りのマス数
        self.margin_x, self.margin_y = margin
        self.width = (len(rows[0]) + self.margin_x * 2) * TILE
        self.height = (len(rows) + self.margin_y * 2) * TILE
        self.rng = np.random.default_rng(11)
        shape = (self.height, self.width)
        self.color = np.zeros((*shape, 3), np.uint8)
        self.level = np.full(shape, SOIL_HEIGHT, np.int16)
        self.material = np.zeros(shape, np.uint8)
        self.glow = np.zeros((*shape, 3), np.uint8)
        self.ys, self.xs = np.mgrid[0 : self.height, 0 : self.width]

    def noise(self, cell: int) -> np.ndarray:
        """なめらかな乱数の模様（0〜1）。cellは模様の粗さ（px）。"""
        grid = self.rng.random((self.height // cell + 2, self.width // cell + 2)) * 255
        image = Image.fromarray(grid.astype(np.uint8)).resize(
            (grid.shape[1] * cell, grid.shape[0] * cell), Image.Resampling.BICUBIC
        )
        return np.asarray(image, float)[: self.height, : self.width] / 255

    def paint(self, mask: np.ndarray, ramp: list[str], tone: np.ndarray) -> None:
        """toneの0〜1を階調の番号に丸めて塗る。境目は市松に散らす。"""
        checker = ((self.xs + self.ys) % 2 - 0.5) * 0.5
        index = np.clip(tone * len(ramp) + checker * 0.6, 0, len(ramp) - 1).astype(int)
        self.color[mask] = np.array([rgb(c) for c in ramp], np.uint8)[index][mask]

    def corner(self, x: float, y: float) -> tuple[float, float]:
        """マスの左上のpx。"""
        return (x + self.margin_x) * TILE, (y + self.margin_y) * TILE

    def is_open(self, x: int, y: int) -> bool:
        rows = self.rows
        # 門の外は、余白の端まで通路を延ばす
        inner = min(max(x, 0), len(rows[0]) - 1)
        if y < 0 or y >= len(rows):
            return False
        return rows[y][inner] not in "#R*FW"


def soften(mask: np.ndarray, radius: float) -> np.ndarray:
    image = Image.fromarray((mask * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(radius))
    return np.asarray(image, float) / 255


def grow(mask: np.ndarray, size: int) -> np.ndarray:
    image = Image.fromarray((mask * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(size * 2 + 1))
    return np.asarray(image) > 0


def carve(g: Ground) -> np.ndarray:
    """掘った場所の形。角を丸め、縁を少し崩す。"""
    tiles = np.zeros((g.height, g.width), bool)
    for y in range(-g.margin_y, len(g.rows) + g.margin_y):
        for x in range(-g.margin_x, len(g.rows[0]) + g.margin_x):
            if g.is_open(x, y):
                left, top = map(int, g.corner(x, y))
                tiles[top : top + TILE, left : left + TILE] = True
    edge = (g.noise(7) - 0.5) * 0.3 + (g.noise(3) - 0.5) * 0.14
    return soften(tiles, 4.2) + edge > 0.47


def soil_top(g: Ground, dug: np.ndarray) -> None:
    tone = g.noise(30) * 0.45 + g.noise(9) * 0.35 + g.noise(4) * 0.2
    g.paint(~dug, SOIL, np.clip((tone - 0.28) * 1.5, 0, 1))
    g.level[~dug] = SOIL_HEIGHT
    lumps = (g.noise(11) > 0.7) & ~grow(dug, 3)
    g.level[lumps] += 1
    # 土に埋まった小石と、縁に生えた苔
    for _ in range(520):
        x, y = g.rng.integers(2, g.width - 4), g.rng.integers(2, g.height - 4)
        if dug[y - 1 : y + 3, x - 1 : x + 4].any():
            continue
        w = int(g.rng.integers(1, 4))
        g.color[y : y + 2, x : x + w] = rgb(SOIL[4])
        g.color[y, x : x + w] = rgb("#5d4c70")
        g.level[y : y + 2, x : x + w] = SOIL_HEIGHT + 1
    rim = grow(dug, 4) & ~dug
    ragged = g.noise(5)
    g.paint(rim & (ragged > 0.3), MOSS, np.clip(ragged * 0.9 - 0.15, 0, 1))
    inner = grow(dug, 1) & ~dug
    g.paint(inner, MOSS, 0.45 + g.noise(4) * 0.6)
    tuft = rim & (g.noise(3) > 0.66)
    g.level[tuft] += 1


def floor(g: Ground, dug: np.ndarray) -> None:
    g.level[dug] = 0
    near = soften(~dug, 5)
    tone = 0.62 + (g.noise(22) - 0.5) * 0.4 + (g.noise(6) - 0.5) * 0.35 - near * 0.55
    g.paint(dug, PATH, np.clip(tone, 0, 1))
    mossy = dug & (near + g.noise(10) * 0.7 > 0.86)
    g.paint(mossy, MOSS[:3], g.noise(4))
    for _ in range(420):
        x, y = g.rng.integers(2, g.width - 4), g.rng.integers(2, g.height - 4)
        if not dug[y - 1 : y + 3, x - 1 : x + 4].all():
            continue
        g.color[y : y + 2, x : x + 3] = rgb(PATH[1])
        g.color[y, x : x + 2] = rgb(PATH[4])
        g.level[y : y + 2, x : x + 2] = 1


def rocks(g: Ground) -> None:
    for y, row in enumerate(g.rows):
        for x, letter in enumerate(row):
            if letter != "R":
                continue
            left, top = g.corner(x + 0.5, y + 0.5)
            for dx, dy, r, h in ((-3, 1, 9, 19), (5, -2, 7, 22), (4, 6, 5, 16)):
                d = np.hypot(g.xs - left - dx, (g.ys - top - dy) * 1.1)
                facet = np.floor((np.arctan2(g.ys - top - dy, g.xs - left - dx) + math.pi) * 1.1) % 3
                m = d < r + facet * 0.6
                g.paint(m, ROCK, np.clip(0.75 - (g.xs - left) * 0.025 - facet * 0.12, 0, 1))
                g.level[m] = (h - (d / 3).astype(int))[m]
                g.material[m] = MATERIAL_STONE


def buried_light(g: Ground, dug: np.ndarray) -> None:
    """掘ると種が出る、光る土。細い光の脈と粒で見せる。"""
    for y, row in enumerate(g.rows):
        for x, letter in enumerate(row):
            if letter not in GEM:
                continue
            ramp = GEM[letter]
            left, top = map(int, g.corner(x, y))
            for _ in range(9):
                px, py = left + int(g.rng.integers(2, 21)), top + int(g.rng.integers(2, 21))
                size = int(g.rng.integers(1, 3))
                area = (slice(py, py + size + 1), slice(px, px + size))
                if dug[area].any():
                    continue
                g.color[area], g.glow[area] = rgb(ramp[1]), rgb(ramp[1])
                g.color[py, px] = g.glow[py, px] = rgb(ramp[2])
                g.level[area] = SOIL_HEIGHT + 2
                cx, cy = px, py
                for _ in range(7):
                    cx += int(g.rng.integers(-1, 2))
                    cy += int(g.rng.integers(-1, 2))
                    if not dug[cy, cx] and not g.glow[cy, cx].any():
                        g.color[cy, cx] = rgb(ramp[0])
                        g.glow[cy, cx] = np.array(rgb(ramp[0])) // 2


def home_floor(g: Ground, dug: np.ndarray, home: list[int]) -> None:
    """魔女の広間の石畳と、光る魔法陣。"""
    cx, cy = g.corner(home[0] + 0.5, home[1] + 0.5)
    reach = np.hypot(g.xs - cx, g.ys - cy) + (g.noise(6) - 0.5) * 16
    paved = dug & (reach < 58)
    row = (g.ys // 10).astype(int)
    shift = row % 2 * 7
    column = ((g.xs + shift) // 14).astype(int)
    seam = (g.ys % 10 == 0) | ((g.xs + shift) % 14 == 0)
    stone_tone = g.rng.random((200, 200))[row, column] * 0.5 + 0.3 + (g.noise(4) - 0.5) * 0.2
    lit = (g.ys % 10 == 1) | ((g.xs + shift) % 14 == 1)
    g.paint(paved, FLAG, np.clip(stone_tone + lit * 0.18, 0, 1))
    g.color[paved & seam] = rgb("#322a42")
    g.level[paved & ~seam] = 1
    g.material[paved] = MATERIAL_STONE
    canvas = Image.new("L", (g.width, g.height))
    draw = ImageDraw.Draw(canvas)
    for radius in (41, 37, 20):
        draw.ellipse((cx - radius, cy - radius, cx + radius, cy + radius), outline=255)
    points = [(cx + math.sin(i * math.tau / 7) * 36, cy - math.cos(i * math.tau / 7) * 36) for i in range(7)]
    for i in range(7):
        draw.line((points[i], points[(i + 3) % 7]), fill=200)
    for i in range(14):
        a = (i + 0.5) * math.tau / 14
        x, y = cx + math.sin(a) * 39, cy - math.cos(a) * 39
        draw.rectangle((x - 1, y - 1, x + 1, y + 1), fill=255)
    lines = (np.asarray(canvas) > 0) & paved & (g.noise(5) > 0.22)
    g.color[lines] = rgb("#8ff0d0")
    g.glow[lines] = rgb("#58c9a8")


def garden_wall(g: Ground, dug: np.ndarray) -> None:
    """遊ぶ範囲を囲む、崩れかけた石塀。"""
    left, top = g.corner(0, 0)
    right, bottom = g.corner(len(g.rows[0]), len(g.rows))
    dx = np.maximum(left - g.xs, g.xs - right + 1)
    dy = np.maximum(top - g.ys, g.ys - bottom + 1)
    out = np.maximum(dx, dy)
    ring = (out > 2) & (out <= 15) & ~dug
    along = np.where(dx > dy, g.ys, g.xs).astype(int)
    course = (out > 8).astype(int)
    block = (along + course * 9) // 17
    seam = ((along + course * 9) % 17 == 0) | (out == 9)
    broken = g.rng.random((3, 400))
    drop = (broken[course, block] * 9).astype(int)
    drop = np.where(broken[course, block] > 0.8, 9, drop // 2)
    tone = 0.35 + g.rng.random((3, 400))[course, block] * 0.4 + (g.noise(3) - 0.5) * 0.3
    g.paint(ring, STONE, np.clip(tone, 0, 1))
    g.level[ring] = (22 - drop)[ring]
    g.color[ring & seam] = rgb(STONE[0])
    g.level[ring & seam] = 14
    g.material[ring] = MATERIAL_STONE
    ivy = ring & (g.noise(13) * 0.7 + g.noise(4) * 0.3 > 0.6)
    g.paint(ivy, MOSS, g.noise(3) * 0.8 + 0.2)
    g.level[ivy] += 1


def roots(g: Ground, dug: np.ndarray) -> None:
    """石塀の外から這い込む大樹の根。"""
    paths = [
        ([(-4.5, -4.5), (-1, -3.4), (3, -4.4), (7, -2.6), (11, -4), (15, -2.4), (19.5, -4.4)], 17, 9),
        ([(-4.5, -1.6), (-2.6, 1), (-3.4, 5), (-2, 8), (-3.2, 12), (-1.9, 16), (-3.6, 20)], 13, 9),
        ([(19.5, 0), (17, 3), (17.8, 7), (16.4, 10.4), (17.6, 17), (16.6, 21), (18, 25)], 14, 9),
        ([(-4.5, 22), (0, 20.6), (4, 22.4), (8, 20.9), (12, 22.6), (19.5, 21)], 17, 10),
        ([(-4.5, -8.6), (1, -7), (6, -8.8), (12, -6.8), (19.5, -8.2)], 20, 14),
        ([(-4.5, 26.5), (2, 25), (8, 27), (13, 25.2), (19.5, 26.8)], 22, 15),
        ([(3, -4), (4.4, -1.6), (5.4, 0.3), (6.6, 0.7)], 7, 2),
        ([(12, 21.5), (11, 19.4), (8.6, 18.5), (6, 18.6)], 7, 2),
    ]
    for points, start, end in paths:
        smooth = []
        padded = [points[0], *points, points[-1]]
        for a, b, c, d in zip(padded, padded[1:], padded[2:], padded[3:]):
            for t in np.linspace(0, 1, 24, endpoint=False):
                smooth.append([
                    0.5 * (2 * q + (r - p) * t + (2 * p - 5 * q + 4 * r - s) * t**2 + (3 * q - p - 3 * r + s) * t**3)
                    for p, q, r, s in zip(a, b, c, d)
                ])
        fibre = g.rng.random((60, 9))
        for i, (x, y) in enumerate(smooth):
            px, py = g.corner(x, y)
            radius = start + (end - start) * i / len(smooth) + math.sin(i * 0.4) * 1.2
            x0, x1 = max(int(px - radius), 0), min(int(px + radius) + 1, g.width)
            y0, y1 = max(int(py - radius), 0), min(int(py + radius) + 1, g.height)
            if x0 >= x1 or y0 >= y1:
                continue
            area = (slice(y0, y1), slice(x0, x1))
            d = np.hypot(g.xs[area] - px, g.ys[area] - py) / radius
            bump = SOIL_HEIGHT + (np.sqrt(np.clip(1 - d * d, 0, 1)) * radius * 1.25).astype(int)
            m = (d < 1) & ~dug[area] & (bump > g.level[area])
            # 根の向きに沿って筋を通す
            ahead, behind = smooth[min(i + 1, len(smooth) - 1)], smooth[max(i - 1, 0)]
            tx, ty = ahead[0] - behind[0], ahead[1] - behind[1]
            size = math.hypot(tx, ty) or 1.0
            across = ((g.ys[area] - py) * tx - (g.xs[area] - px) * ty) / size / radius
            strand = np.clip((across + 1) * 4.5 + math.sin(i * 0.21) * 0.8, 0, 8).astype(int)
            tone = 0.5 - across * 0.28 + (fibre[i // 7 % 60][strand] - 0.5) * 0.5 - d * 0.12
            index = np.clip(tone * 5, 0, 4).astype(int)
            g.color[area][m] = np.array([rgb(c) for c in WOOD], np.uint8)[index][m]
            g.level[area][m] = bump[m]
            g.material[area][m] = MATERIAL_WOOD


def cliff_faces() -> Image.Image:
    """土、石、木の側面。縦に3段並べる。"""
    rng = np.random.default_rng(5)
    image = Image.new("RGB", (48, 48 * 3))
    for band, ramp in enumerate((["#3a2740", "#553a4c", "#74505a", "#966c66"], STONE[:4], WOOD[:4])):
        for y in range(48):
            for x in range(48):
                if band == 0:
                    layer = (y + round(math.sin(x * math.tau / 48) * 1.6)) // 3
                    level = [1, 2, 1, 0, 2, 1, 3, 1][layer % 8] - (rng.random() < 0.16) + (rng.random() < 0.12)
                elif band == 1:
                    seam = y % 7 == 0 or (x + y // 7 * 6) % 12 == 0
                    level = 0 if seam else 2 + (rng.random() < 0.25)
                else:
                    level = 1 + (math.sin(x * math.tau / 6) > 0) + (rng.random() < 0.2)
                image.putpixel((x, band * 48 + 47 - y), rgb(ramp[min(max(level, 0), 3)]))
    return image


def main() -> None:
    data = json.loads((OUT / "map.json").read_text())
    g = Ground(data["rows"], data["margin"])
    dug = carve(g)
    soil_top(g, dug)
    floor(g, dug)
    garden_wall(g, dug)
    roots(g, dug)
    rocks(g)
    buried_light(g, dug)
    home_floor(g, dug, data["home"])
    shape = np.dstack([g.level.clip(0, 255).astype(np.uint8), g.material * 100, np.zeros_like(g.material)])
    Image.fromarray(g.color).save(OUT / "ground.png")
    Image.fromarray(shape).save(OUT / "ground_shape.png")
    Image.fromarray(g.glow).save(OUT / "ground_glow.png")
    cliff_faces().save(OUT / "cliff.png")


if __name__ == "__main__":
    main()
