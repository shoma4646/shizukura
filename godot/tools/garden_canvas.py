"""庭園の生き物を描くための画布。

楕円や管を重ねて置くと、1ドットごとに奥行きと面の向きを求め、
色を数段の階調に丸める。体の部品を動かすだけでコマが作れ、
面の向きも画像に残るので、Godot側の灯りが体の丸みに沿って当たる。
"""

import math

import numpy as np
from PIL import Image

LIGHT = np.array([-0.45, -0.7, 0.55])
LIGHT = LIGHT / np.linalg.norm(LIGHT)
OUTLINE = "#160f20"


def rgb(value: str) -> tuple[int, int, int]:
    return tuple(int(value[i : i + 2], 16) for i in (1, 3, 5))


class Canvas:
    """部品を重ねて1コマを作る。xは右、yは下、zは手前が正。"""

    def __init__(self, width: int, height: int) -> None:
        self.width, self.height = width, height
        self.color = np.zeros((height, width, 3), np.float64)
        self.alpha = np.zeros((height, width), bool)
        self.depth = np.full((height, width), -1e9)
        self.normal = np.zeros((height, width, 3))
        self.normal[..., 2] = 1.0
        self.glow = np.zeros((height, width, 3), np.float64)
        ys, xs = np.mgrid[0:height, 0:width]
        self.px, self.py = xs + 0.5, ys + 0.5

    def _stamp(self, mask, depth, normal, ramp: list[str], glow: float, bias: float = 0.0) -> None:
        mask = mask & (depth > self.depth)
        if not mask.any():
            return
        lit = np.clip(normal @ LIGHT * 0.5 + 0.5 + bias, 0.0, 0.999)
        # 面の境目を1ドットおきに揺らし、階調の段差をなじませる
        checker = ((self.px + self.py).astype(int) % 2 - 0.5) * 0.5
        level = np.clip((lit * len(ramp) + checker * 0.35).astype(int), 0, len(ramp) - 1)
        colors = np.array([rgb(c) for c in ramp], float)[level]
        self.color[mask] = colors[mask]
        self.normal[mask] = normal[mask]
        self.depth[mask] = depth[mask]
        self.alpha |= mask
        self.glow[mask] = colors[mask] * glow

    def ball(self, x, y, rx, ry, ramp, z=0.0, rz=None, turn=0.0, glow=0.0, bias=0.0) -> None:
        """楕円の球。turnは時計回りの傾き（ラジアン）。"""
        rz = min(rx, ry) if rz is None else rz
        c, s = math.cos(turn), math.sin(turn)
        dx, dy = self.px - x, self.py - y
        u, v = (dx * c + dy * s) / rx, (-dx * s + dy * c) / ry
        left = 1.0 - u * u - v * v
        w = np.sqrt(np.clip(left, 0.0, 1.0))
        nu, nv, nw = u / rx, v / ry, w / rz
        normal = np.stack([nu * c - nv * s, nu * s + nv * c, nw], -1)
        normal /= np.maximum(np.linalg.norm(normal, axis=-1, keepdims=True), 1e-6)
        self._stamp(left > 0, z + w * rz, normal, ramp, glow, bias)

    def tube(self, points, radii, ramp, z=0.0, glow=0.0, bias=0.0) -> None:
        """点をつなぐ管。脚、首、尾、角に使う。"""
        for (a, b), (ra, rb) in zip(zip(points, points[1:]), zip(radii, radii[1:])):
            ax, ay, bx, by = *a, *b
            length = max((bx - ax) ** 2 + (by - ay) ** 2, 1e-6)
            t = np.clip(((self.px - ax) * (bx - ax) + (self.py - ay) * (by - ay)) / length, 0, 1)
            dx, dy = self.px - (ax + t * (bx - ax)), self.py - (ay + t * (by - ay))
            radius = np.maximum(ra + t * (rb - ra), 0.55)
            u, v = dx / radius, dy / radius
            left = 1.0 - u * u - v * v
            w = np.sqrt(np.clip(left, 0.0, 1.0))
            self._stamp(left > 0, z + w * radius, np.stack([u, v, w], -1), ramp, glow, bias)

    def skirt(self, x, top, bottom, r_top, r_bottom, ramp, z=0.0, lean=0.0, folds=0, bias=0.0) -> None:
        """裾の広がる布。下端は平らに切る。foldsはひだの数。"""
        t = np.clip((self.py - top) / (bottom - top), 0, 1)
        radius = r_top + (r_bottom - r_top) * t**1.3
        u = (self.px - x - lean * (1 - t)) / radius
        w = np.sqrt(np.clip(1.0 - u * u, 0.0, 1.0))
        inside = (np.abs(u) < 1) & (self.py >= top) & (self.py < bottom)
        ripple = np.sin(u * math.pi * folds) * 0.55 * t if folds else 0.0
        normal = np.stack([u + ripple, np.full_like(u, -0.12), w + 0.15], -1)
        normal /= np.linalg.norm(normal, axis=-1, keepdims=True)
        self._stamp(inside, z + w * radius, normal, ramp, 0.0, bias)

    def shape(self, points, ramp, z=0.0, facing=(0.0, 0.0, 1.0), glow=0.0, bias=0.0) -> None:
        """平らな多角形。布、耳、帽子のつばに使う。facingは面の向き。"""
        inside = np.zeros_like(self.alpha)
        for (ax, ay), (bx, by) in zip(points, points[1:] + points[:1]):
            crosses = (ay > self.py) != (by > self.py)
            slope = (bx - ax) * (self.py - ay) / ((by - ay) or 1e-9) + ax
            inside ^= crosses & (self.px < slope)
        normal = np.array(facing, float) / np.linalg.norm(facing)
        normals = np.broadcast_to(normal, (*self.alpha.shape, 3))
        self._stamp(inside, np.full(self.alpha.shape, float(z)), normals, ramp, glow, bias)

    def dots(self, color: str, *points, glow: float = 0.0) -> None:
        """目や口など、1ドット単位で位置を決めるもの。"""
        for x, y in points:
            x, y = int(x), int(y)
            if 0 <= x < self.width and 0 <= y < self.height:
                self.color[y, x] = rgb(color)
                self.glow[y, x] = np.array(rgb(color), float) * glow
                self.alpha[y, x] = True
                self.depth[y, x] = max(self.depth[y, x], 0.0)

    def finish(self, gap: float = 3.5, outline: str = OUTLINE):
        """部品の境目を暗くし、外周に1ドットの輪郭を足して3枚の画像にする。"""
        color, alpha, glow = self.color.copy(), self.alpha.copy(), self.glow.copy()
        dark = np.array(rgb(outline), float)
        edge = np.zeros_like(alpha)
        for axis, step in ((0, 1), (0, -1), (1, 1), (1, -1)):
            near = np.roll(self.depth, step, axis)
            solid = np.roll(self.alpha, step, axis)
            color_step = self.alpha & solid & (near - self.depth > gap) & (self.glow.sum(-1) < 380)
            color[color_step] = self.color[color_step] * 0.45 + dark * 0.55
            edge |= solid & ~self.alpha
        edge[0, :] &= self.alpha[1, :] | self.alpha[0, :]
        color[edge] = dark
        # 光る部分の周りは、黒い線で囲むと光って見えないので輪郭も光らせる
        for axis, step in ((0, 1), (0, -1), (1, 1), (1, -1)):
            near = np.roll(self.glow, step, axis)
            halo = edge & (near.sum(-1) > 330)
            color[halo] = np.maximum(color[halo], near[halo] * 0.42)
            glow[halo] = np.maximum(glow[halo], near[halo] * 0.3)
        alpha |= edge
        base = np.dstack([color, alpha * 255.0]).clip(0, 255).astype(np.uint8)
        flipped = self.normal * np.array([1.0, -1.0, 1.0])
        bump = ((flipped * 0.5 + 0.5) * 255).clip(0, 255).astype(np.uint8)
        return Image.fromarray(base, "RGBA"), Image.fromarray(bump, "RGB"), Image.fromarray(
            glow.clip(0, 255).astype(np.uint8), "RGB"
        )
