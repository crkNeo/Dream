class_name TdMarker
extends Node2D
## 地上的東西：碎屑，或離開夢的門。

var ground := Vector2.ZERO
var is_exit := false
var is_open := false:
	set(value):
		if value and not is_open:
			Sounds.play(&"gate_open")
		is_open = value
## 有場景美術時用圖，沒有就畫簡單的形狀。
var atlas: DreamAtlas
var sheet_material: ShaderMaterial

var _clock := 0.0
var _sprite: Sprite2D
var _shown := ""


func _process(delta: float) -> void:
	_clock += delta
	if atlas != null:
		_show_part()
	queue_redraw()


## 門上方飄著的記號：鎖著是青色的鎖孔，打開是金色的箭頭。
func _draw_sign() -> void:
	var top := -92.0 + roundf(sin(_clock * 2.4) * 2.0)
	var tint := Color(1.0, 0.85, 0.5) if is_open else Color(0.45, 1.0, 0.9)
	var edge := PackedVector2Array()
	for corner: Vector2 in [Vector2(0, -9), Vector2(9, 0), Vector2(0, 9), Vector2(-9, 0)]:
		edge.append(corner + Vector2(0, top))
	draw_colored_polygon(edge, Color(0.05, 0.05, 0.12, 0.8))
	edge.append(edge[0])
	draw_polyline(edge, tint, 1.0)
	if is_open:
		draw_rect(Rect2(-1, top - 4, 2, 6), tint)
		draw_rect(Rect2(-3, top + 1, 6, 1), tint)
		draw_rect(Rect2(-2, top + 2, 4, 1), tint)
	else:
		draw_rect(Rect2(-2, top - 4, 4, 4), tint)
		draw_rect(Rect2(-1, top, 2, 4), tint)


func _show_part() -> void:
	var part := "shard"
	if is_exit:
		part = "door_open" if is_open else "door_shut"
	if _sprite == null:
		_sprite = Sprite2D.new()
		_sprite.centered = false
		_sprite.region_enabled = true
		_sprite.texture = atlas.albedo
		_sprite.material = sheet_material
		_sprite.show_behind_parent = true
		add_child(_sprite)
	if part != _shown:
		_shown = part
		var slice: Array = atlas.parts[part][0]
		_sprite.region_rect = Rect2(slice[0], slice[1], slice[2], slice[3])
		_sprite.offset = Vector2(slice[4], slice[5])
	if not is_exit:
		_sprite.position.y = roundf(sin(_clock * 2.4) * 2.0) - 5.0


func _draw() -> void:
	if atlas != null:
		if is_exit:
			_draw_sign()
		return
	if is_exit:
		var glow := Color(1.0, 0.85, 0.5) if is_open else Color(0.35, 0.35, 0.45)
		draw_set_transform_matrix(TdActor.GROUND_BASIS)
		draw_circle(Vector2.ZERO, 22.0, Color(glow, 0.25))
		draw_set_transform_matrix(Transform2D.IDENTITY)
		draw_rect(Rect2(-15, -52, 30, 52), Color(0.2, 0.16, 0.24))
		draw_rect(Rect2(-11, -48, 22, 48), Color(glow, 0.9 if is_open else 0.5))
		return
	var lift := sin(_clock * 3.0) * 2.0 - 10.0
	draw_circle(Vector2(0, lift), 9.0, Color(0.6, 0.8, 1.0, 0.18))
	draw_colored_polygon(
		PackedVector2Array(
			[Vector2(0, lift - 6), Vector2(4, lift), Vector2(0, lift + 6), Vector2(-4, lift)]
		),
		Color(0.7, 0.88, 1.0)
	)
