"""掘れる庭園の地面の材料を生成する。

掘る前の土と掘ったあとの床を、別々の絵として全面に描く。どちらを見せるか、縁に
苔をどう付けるかは、掘った形が決まってからGodot側（dig_ground.gd）で1ドットずつ選ぶ。

使い方: python3 tools/generate_dig_ground.py （Pillowとnumpyが必要）
"""

import json
from pathlib import Path

import numpy as np
from PIL import Image

import generate_garden_ground as garden

OUT = Path(__file__).resolve().parent.parent / "assets" / "dig"
# 岩と、遊ぶ範囲の外は、隣を掘られても崩れない
KEEP = 255


def ramp_index(g: garden.Ground, steps: int, tone: np.ndarray) -> np.ndarray:
    """Ground.paintと同じ丸め方で、階調の番号だけを返す。"""
    checker = ((g.xs + g.ys) % 2 - 0.5) * 0.5
    return np.clip(tone * steps + checker * 0.6, 0, steps - 1).astype(np.uint8)


def to_byte(values: np.ndarray) -> np.ndarray:
    return np.clip(np.round(values * 255), 0, 255).astype(np.uint8)


def save(name: str, *channels: np.ndarray) -> None:
    Image.fromarray(np.dstack(channels)).save(OUT / f"{name}.png")


def main() -> None:
    data = json.loads((OUT / "map.json").read_text())
    rows, margin = data["rows"], data["margin"]

    soil = garden.Ground(rows, margin)
    nothing = np.zeros((soil.height, soil.width), bool)
    garden.soil_top(soil, nothing)
    garden.garden_wall(soil, nothing)
    garden.roots(soil, nothing)
    before_rocks = soil.level.copy()
    garden.rocks(soil)
    rock = soil.level != before_rocks
    garden.buried_light(soil, nothing)

    floor = garden.Ground(rows, margin)
    everything = ~nothing
    garden.floor(floor, everything)
    pebble = floor.level > 0
    garden.home_floor(floor, everything, data["home"])
    paved = floor.material == garden.MATERIAL_STONE

    g = garden.Ground(rows, margin)
    left, top = map(int, g.corner(0, 0))
    right, bottom = map(int, g.corner(len(rows[0]), len(rows)))
    outside = (g.xs < left) | (g.xs >= right) | (g.ys < top) | (g.ys >= bottom)
    # 掘った形の縁を崩す量。-0.25〜0.25を0〜250に置く
    edge = np.clip((g.noise(7) - 0.5) * 0.3 + (g.noise(3) - 0.5) * 0.14, -0.25, 0.25)
    edge = np.round((edge + 0.25) * 500).astype(np.uint8)
    edge[rock | outside] = KEEP
    path_tone = 0.62 + (g.noise(22) - 0.5) * 0.4 + (g.noise(6) - 0.5) * 0.35
    ragged = g.noise(5)
    rim = ramp_index(g, len(garden.MOSS), np.clip(ragged * 0.9 - 0.15, 0, 1)) + 1
    rim[ragged <= 0.3] = 0
    tuft = (g.noise(3) > 0.66).astype(np.uint8)
    # 根や塀には苔の縁取りを付けない
    bare = (soil.material == garden.MATERIAL_SOIL).astype(np.uint8)
    inner = ramp_index(g, len(garden.MOSS), 0.45 + g.noise(4) * 0.6)
    fixed = np.where(paved, 2, np.where(pebble, 1, 0)).astype(np.uint8)

    save("soil", soil.color)
    save("soil_glow", soil.glow)
    save("soil_shape", soil.level.clip(0, 255).astype(np.uint8), soil.material * 100, bare)
    save("floor", floor.color)
    save("floor_glow", floor.glow)
    save("floor_shape", floor.level.astype(np.uint8), floor.material * 100, fixed)
    save("dig_edge", edge, to_byte(path_tone), to_byte(g.noise(10)))
    save("dig_moss", rim + tuft * 8, inner, ramp_index(g, 3, g.noise(4)))
    (OUT / "ramps.json").write_text(
        json.dumps({"path": [garden.rgb(c) for c in garden.PATH], "moss": [garden.rgb(c) for c in garden.MOSS]}) + "\n"
    )


if __name__ == "__main__":
    main()
