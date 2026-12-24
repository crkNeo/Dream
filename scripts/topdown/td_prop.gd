class_name TdProp
extends Node2D
## 站在地上的東西：房子、樹、路燈、車。和角色一起排前後，擋住主角時會變透明。

const T := TdMap.TILE
const HEIGHTS := {
	DreamLayout.BUILDING: 58.0,
	DreamLayout.TREE: 54.0,
	DreamLayout.LAMP: 62.0,
	DreamLayout.LOW: 17.0,
}

var type := DreamLayout.TREE
var ground := Vector2.ZERO
var theme: DreamTheme
var player: TdPlayer


func setup(cell: Vector2i, cell_type: int, dream: DreamTheme, target: TdPlayer) -> void:
	type = cell_type
	theme = dream
	player = target
	ground = TdMap.cell_center(cell)
	position = TdMap.to_screen(ground)


func _process(delta: float) -> void:
	var height: float = HEIGHTS[type]
	var offset := player.position - position
	var is_behind := offset.y < 0.0 and offset.y > -height and absf(offset.x) < T * 1.1
	var hides := is_behind and type != DreamLayout.LOW and type != DreamLayout.LAMP
	modulate.a = move_toward(modulate.a, 0.35 if hides else 1.0, delta * 5.0)


func _draw() -> void:
	match type:
		DreamLayout.BUILDING:
			_draw_box(HEIGHTS[type], T, theme.building)
		DreamLayout.LOW:
			_draw_box(HEIGHTS[type], T * 0.82, theme.low)
		DreamLayout.TREE:
			_draw_tree()
		DreamLayout.LAMP:
			_draw_lamp()


func _draw_box(height: float, half: float, color: Color) -> void:
	var up := Vector2(0, -height)
	var left := Vector2(-half, 0)
	var right := Vector2(half, 0)
	var back := Vector2(0, -half * 0.5)
	var front := Vector2(0, half * 0.5)
	draw_colored_polygon(
		PackedVector2Array([left, front, front + up, left + up]), color.darkened(0.45)
	)
	draw_colored_polygon(
		PackedVector2Array([front, right, right + up, front + up]), color.darkened(0.6)
	)
	draw_colored_polygon(PackedVector2Array([back + up, right + up, front + up, left + up]), color)


func _draw_tree() -> void:
	draw_circle(Vector2(0, -1), 10.0, Color(0, 0, 0, 0.25))
	draw_rect(Rect2(-3, -20, 6, 20), theme.plant.darkened(0.6))
	draw_circle(Vector2(0, -30), 17.0, theme.plant.darkened(0.25))
	draw_circle(Vector2(-3, -36), 13.0, theme.plant)


func _draw_lamp() -> void:
	draw_set_transform_matrix(TdActor.GROUND_BASIS)
	draw_circle(Vector2.ZERO, 62.0, Color(theme.light, 0.06))
	draw_circle(Vector2.ZERO, 38.0, Color(theme.light, 0.08))
	draw_set_transform_matrix(Transform2D.IDENTITY)
	draw_rect(Rect2(-1.5, -58, 3, 58), theme.building.darkened(0.2))
	draw_rect(Rect2(-5, -62, 10, 6), theme.light)
