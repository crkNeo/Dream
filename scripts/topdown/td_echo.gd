class_name TdEcho
extends RefCounted
## 照著一段紀錄重做一遍：先站在起點等，再照原本的路線走、照原本的時間出手。

const TINT := Color(0.42, 0.62, 1.0)


## 某一刻的位置和姿勢。
class Pose:
	extends RefCounted
	var ground := Vector2.ZERO
	var aim := Vector2.RIGHT
	var action := "idle"
	var frame := 0
	var spot := Vector2.ZERO
	var region := Rect2()


## 半透明的藍色影子。
class Shade:
	extends Sprite2D

	func dress(from: TdActor) -> void:
		texture = from.figure.texture
		offset = from.figure.offset
		centered = false
		region_enabled = true
		material = from.figure.material.duplicate()
		var look := material as ShaderMaterial
		look.set_shader_parameter(&"outline_light", Vector3.ZERO)
		look.set_shader_parameter(&"white", 0.0)

	func copy(pose: Pose, power: float) -> void:
		visible = power > 0.01
		position = pose.spot + Vector2(0, -1)
		region_rect = pose.region
		var tint := Vector4(TINT.r, TINT.g, TINT.b, power)
		(material as ShaderMaterial).set_shader_parameter(&"ghost", tint)


## 按鈴時站在主角要被拉回去的地方：一個發亮的影子，頭上一個往回的箭頭。
class Target:
	extends Node2D
	var life := 1.0
	var _age := 0.0
	var _body := Shade.new()

	func dress(from: TdActor, look: ShaderMaterial) -> void:
		_body.dress(from)
		_body.material = look
		add_child(_body)
		var pose := Pose.new()
		pose.region = from.figure.region_rect
		_body.copy(pose, 0.7)

	func _physics_process(delta: float) -> void:
		if Feel.is_frozen():
			return
		_age += delta
		queue_redraw()
		if _age >= life:
			queue_free()

	func _draw() -> void:
		# 倒著轉的一圈，越來越滿。
		var part := clampf(_age / life, 0.0, 1.0)
		var at := Vector2(0, -66)
		draw_arc(at, 9.0, -PI * 0.5, -PI * 0.5 - TAU * part, 28, Color(1, 1, 1), 3.0)
		draw_arc(at, 9.0, 0.0, TAU, 28, Color(TINT, 0.6), 1.0)
		draw_colored_polygon(
			PackedVector2Array([at + Vector2(-5, 0), at + Vector2(3, -5), at + Vector2(3, 5)]),
			Color(1, 1, 1)
		)


var _beats: Array[TdTape.Beat] = []
var _wait := 0.0
var _pace := 1.0
var _time := 0.0
var _body: Shade
var _sheet: FigureSheet


func start(beats: Array[TdTape.Beat], wait: float, pace: float) -> void:
	_beats = beats
	_wait = wait
	_pace = pace
	_time = 0.0


func is_empty() -> bool:
	return _beats.is_empty()


func first() -> TdTape.Beat:
	return _beats[0]


## 已經離開起點，開始重做了。
func has_begun() -> bool:
	return _time > _wait


## 回傳是否重做完了。
func advance(delta: float) -> bool:
	_time += delta
	if _body != null:
		var pose := now()
		_body.copy(pose, 0.85)
	return is_empty() or _time >= _wait + (_beats.size() - 1) / TdTape.RATE / _pace


## 現在該在哪裡、什麼姿勢。
func now() -> Pose:
	if is_empty():
		return null
	var at := clampf((_time - _wait) * _pace * TdTape.RATE, 0.0, _beats.size() - 1.0)
	var beat := _beats[int(at)]
	var next := _beats[mini(int(at) + 1, _beats.size() - 1)]
	var pose := Pose.new()
	pose.ground = beat.ground.lerp(next.ground, at - int(at))
	pose.aim = beat.aim
	pose.action = beat.action
	pose.frame = beat.frame
	pose.spot = TdMap.to_screen(pose.ground).round()
	if _body != null:
		pose.region = _sheet.region(pose.action, pose.frame, FigureSheet.direction_of(pose.aim))
	return pose


## 哪幾格要出手：x 是第幾格，y 是從現在起幾毫秒後。最後一格一定算一下，站著不動也躲不掉。
func strikes(most: int, gap: float) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	if is_empty():
		return found
	for index: int in range(_beats.size() - 1, -1, -1):
		if not _beats[index].has_struck and index < _beats.size() - 1:
			continue
		var when := _wait + index / TdTape.RATE / _pace
		if found.is_empty() or found[0].y / 1000.0 - when >= gap:
			found.push_front(Vector2i(index, roundi(when * 1000.0)))
		if found.size() >= most:
			break
	return found


## 另外一個自己：只有影子，打不到，也不會被鎖定。
func show_body(from: TdActor, world: Node) -> void:
	_sheet = from.sheet
	_body = Shade.new()
	_body.dress(from)
	world.add_child(_body)
	_body.copy(now(), 0.85)


func stop() -> void:
	if is_instance_valid(_body):
		_body.queue_free()
	_body = null
