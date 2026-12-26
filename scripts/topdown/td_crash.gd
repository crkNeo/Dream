class_name TdCrash
extends Node2D
## 從天上倒下來的路燈。落地之後燈泡閃兩下，燒掉。圖由 tools/bake/crash.py 產生。

const SHEET := preload("res://art/fx/crash.png")
const CELL := Vector2(200, 150)
## 圖上路燈底座踩在哪裡。
const FOOT := Vector2(62, 122)
const COLUMNS := 6
## 最後兩格是躺平：亮著的、燒掉的。
const LAID := 10
const LIGHT := Color(1.0, 0.86, 0.52)
## 躺平時燈泡在底座右邊多遠。
const HEAD := Vector2(78, 12)
const STAY := 1.0

var time := 0.3
var age := 0.0
var has_landed := false

var _left := STAY
var _floor := Node2D.new()


func _init() -> void:
	_floor.z_index = -2
	_floor.draw.connect(_draw_floor)
	add_child(_floor)


func place_at(at: Vector2, map: TdMap) -> void:
	position = TdMap.to_screen(at).round()
	if map != null:
		position.y += map.drop_at(at)


func land() -> void:
	has_landed = true
	Sounds.play(&"crash_down")
	var glass := TdFlipbook.create(TdFlipbook.Kind.GLASS, 64.0, 0.45, LIGHT)
	glass.position = Vector2(-36, 0) + HEAD
	add_child(glass)


func _physics_process(delta: float) -> void:
	if Feel.is_frozen():
		return
	age += delta
	if has_landed:
		_left -= delta
		if _left <= 0.0:
			queue_free()
	elif age > time + 0.5:
		queue_free()
	queue_redraw()
	_floor.queue_redraw()


func _draw() -> void:
	# 立著飛過來，落地時已經倒向一邊。
	var part := clampf(age / time, 0.0, 1.0)
	var pose := mini(int(part * part * LAID), LAID)
	if has_landed:
		pose = LAID if _is_lit() else LAID + 1
	var high := 0.0 if has_landed else 90.0 * sin(part * PI)
	var solid := clampf(_left * 2.5, 0.0, 1.0)
	var at := Vector2(-36.0 * part, -high).round()
	draw_texture_rect_region(
		SHEET, Rect2(at - FOOT, CELL),
		Rect2(Vector2(pose % COLUMNS, pose / COLUMNS) * CELL, CELL), Color(1, 1, 1, solid)
	)


## 剛落地還亮一下，再閃兩次就滅了。
func _is_lit() -> bool:
	var gone := STAY - _left
	return gone < 0.1 or (Feel.flash_enabled and gone < 0.42 and fmod(gone, 0.16) < 0.07)


func _draw_floor() -> void:
	var part := clampf(age / time, 0.0, 1.0)
	_floor.draw_set_transform_matrix(TdActor.GROUND_BASIS)
	if not has_landed:
		_floor.draw_circle(Vector2.ZERO, 40.0 * part, Color(0, 0, 0.06, 0.45 * part))
	_floor.draw_set_transform_matrix(Transform2D.IDENTITY)
	if has_landed and _is_lit():
		_floor.draw_texture_rect(
			preload("res://data/ui_halo.tres"),
			Rect2(Vector2(-36, 0) + HEAD - Vector2(46, 23), Vector2(92, 46)), false,
			Color(LIGHT, 0.6)
		)
