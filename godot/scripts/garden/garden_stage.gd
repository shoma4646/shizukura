class_name GardenStage
extends Node3D
## 庭園の画面に共通する土台。マス目の上に絵と灯りを置く。

const CELLS_PATH := "res://assets/garden/creatures.json"
const MINT := Color(0.36, 1.0, 0.72)
const EMBER := Color(1.0, 0.5, 0.2)
const FLAME := Color(1.0, 0.66, 0.36)
const AZURE := Color(0.32, 0.62, 1.0)
const VIOLET := Color(0.56, 0.36, 1.0)
const SOIL_TOP := 0.64

@export var creature_material: ShaderMaterial
@export var shadow_texture: Texture2D

var _map: GardenMap
var _cells: Dictionary

@onready var _creatures: Node3D = $Creatures


func _load_cells() -> void:
	var sheet: Dictionary = (load(CELLS_PATH) as JSON).data
	_cells = sheet["cells"]
	creature_material.set_shader_parameter("frames", float(sheet["frames"]))


## 絵を1つ置く。tileは小数も使える。
func _place(
	cell: String, tile: Vector2, frame_rate: float = 5.0, height: float = 0.0, shadow: float = 0.0
) -> GardenCreature:
	var creature := GardenCreature.new()
	creature.setup(_cells[cell], creature_material, frame_rate, randf() * 6.0)
	creature.position = _map.to_world(tile, height)
	_creatures.add_child(creature)
	if shadow > 0.0:
		creature.add_shadow(shadow_texture, shadow)
	return creature


## 草は土の壁ぎわに生える。壁のある側へ寄せた位置を返す。
func _wall_spot(tile: Vector2i) -> Vector2:
	var spot := Vector2(tile) + Vector2(randf_range(-0.08, 0.08), 0.2)
	# 手前の壁に寄せると壁に隠れるため、奥と左右だけを見る
	for direction: Vector2i in [Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT]:
		if not _map.is_open(tile + direction):
			return spot + Vector2(direction) * 0.24
	return spot


func _add_lamp(parent: Node3D, color: Color, energy: float, reach: float, height: float) -> void:
	var lamp := OmniLight3D.new()
	lamp.light_color = color
	lamp.light_energy = energy
	lamp.light_specular = 0.0
	lamp.omni_range = reach
	lamp.omni_attenuation = 1.1
	lamp.shadow_enabled = true
	lamp.shadow_bias = 0.04
	lamp.position = Vector3(0.0, height, 0.25)
	parent.add_child(lamp)
