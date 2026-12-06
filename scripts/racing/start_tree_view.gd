class_name StartTreeView
extends Node3D
## Árbol de salida 3D: ámbar, verde y rojo (salida en falso).

const LAMP_RADIUS: float = 0.11
const LAMP_SPACING: float = 0.3
const OFF_ENERGY: float = 0.0
const ON_ENERGY: float = 4.0

var _ambers: Array[StandardMaterial3D] = []
var _green: StandardMaterial3D
var _red: StandardMaterial3D


func build(amber_count: int) -> void:
	var post := MeshInstance3D.new()
	var post_mesh := BoxMesh.new()
	post_mesh.size = Vector3(0.35, 2.8, 0.2)
	post.mesh = post_mesh
	post.position.y = 1.4
	post.material_override = _lamp(UITheme.GRAPHITE)
	add_child(post)
	var y: float = 2.5
	for i in amber_count:
		_ambers.append(_add_lamp(UITheme.AMBER, y))
		y -= LAMP_SPACING
	_green = _add_lamp(UITheme.GREEN, y)
	_red = _add_lamp(UITheme.RED, y - LAMP_SPACING)


func show_light(index: int, green_index: int) -> void:
	for i in _ambers.size():
		_ambers[i].emission_energy_multiplier = ON_ENERGY if i <= index and index < green_index else OFF_ENERGY
	_green.emission_energy_multiplier = ON_ENERGY if index == green_index else OFF_ENERGY


func show_false_start() -> void:
	_red.emission_energy_multiplier = ON_ENERGY


func _add_lamp(color: Color, y: float) -> StandardMaterial3D:
	var mat := _lamp(color.darkened(0.7))
	mat.emission = color
	mat.emission_enabled = true
	mat.emission_energy_multiplier = OFF_ENERGY
	for x in [-0.09, 0.09]:
		var lamp := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = LAMP_RADIUS * 0.5
		mesh.height = LAMP_RADIUS
		lamp.mesh = mesh
		lamp.material_override = mat
		lamp.position = Vector3(x, y, 0.12)
		add_child(lamp)
	return mat


func _lamp(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	return m
