class_name ShopActor
extends Node2D
## 鋪子裡走動的人。沿用戰鬥的動作圖，亮度跟著腳下的燈光變。

const SCREEN := Vector2(270, 98)
const SPEED := 92.0
const RADIUS := 7.0
## 坐著時往前排多少，剛好壓得過椅子，又不會蓋到站在前面的人。
const SEATED_AHEAD := 18.0
const SIT_TIME := 0.28

var sheet: FigureSheet
var ground := Vector2.ZERO
var aim := Vector2(0, 1)
var action := "idle"
## 坐在椅子上時往上抬，並排到椅子前面。
var lift := 0.0
var sort_ahead := 0.0
var glow: Image
var move := Vector2.ZERO
## 不能走進去的東西。
var walls: Array[Rect2] = []

var _figure := Sprite2D.new()
var _phase := randf()
var _route: Array[Vector2] = []


func setup(new_sheet: FigureSheet, at: Vector2) -> void:
	dress(new_sheet)
	_figure.centered = false
	_figure.region_enabled = true
	add_child(_figure)
	place(at)
	_show()


func dress(new_sheet: FigureSheet) -> void:
	sheet = new_sheet
	_figure.texture = sheet.color


static func to_screen(at: Vector2) -> Vector2:
	return SCREEN + Vector2(at.x - at.y, (at.x + at.y) * 0.5)


func place(at: Vector2) -> void:
	ground = at
	position = to_screen(at).round() + Vector2(0, sort_ahead)


## 照順序走過每個點。
func walk(points: Array[Vector2]) -> void:
	_route = points.duplicate()
	if ShopView.is_instant:
		place(_route.back())
		_route.clear()
		return
	while not _route.is_empty():
		await get_tree().physics_frame


func is_walking() -> bool:
	return not _route.is_empty()


func face(at: Vector2) -> void:
	if at.distance_to(ground) > 1.0:
		aim = (at - ground).normalized()


## is_there 為真時本來就坐在那裡，不用演坐下。
func sit(at: Vector2, facing: Vector2, is_there: bool = false) -> void:
	aim = facing
	sort_ahead = SEATED_AHEAD
	if not is_there:
		await _shift_to(at)
	action = "sleep"
	lift = 5.0
	place(at)


func stand(at: Vector2) -> void:
	action = "idle"
	lift = 0.0
	await _shift_to(at)
	sort_ahead = 0.0
	place(at)


## 演一次就停在最後一格，再回到站著。沒有這個動作的人不演。
func perform(title: String, seconds := 1.3) -> void:
	if ShopView.is_instant or not sheet.actions.has(title):
		return
	action = title
	var spent := 0.0
	while spent < seconds:
		await get_tree().physics_frame
		spent += get_physics_process_delta_time()
		_phase = minf(spent / seconds * 1.4, 0.99)
	action = "idle"


func _shift_to(at: Vector2) -> void:
	if ShopView.is_instant:
		return
	var from := ground
	var spent := 0.0
	while spent < SIT_TIME:
		await get_tree().physics_frame
		spent += get_physics_process_delta_time()
		place(from.lerp(at, minf(spent / SIT_TIME, 1.0)))


func _physics_process(delta: float) -> void:
	advance(delta)


func advance(delta: float) -> void:
	var way := move
	if not _route.is_empty():
		var offset := _route[0] - ground
		if offset.length() <= SPEED * delta:
			place(_route.pop_front())
			way = Vector2.ZERO
		else:
			way = offset.normalized()
	if way != Vector2.ZERO:
		aim = way
		var step := way * SPEED * delta
		if _route.is_empty():
			_slide(step)
		else:
			place(ground + step)
		_phase += step.length() / 34.0
	else:
		_phase += delta * (0.42 if action == "sleep" else 0.55)
	_show(way != Vector2.ZERO or not _route.is_empty())


func can_stand(at: Vector2) -> bool:
	if not Rect2(6, 6, 292, 192).has_point(at):
		return false
	for wall: Rect2 in walls:
		if wall.grow(RADIUS).has_point(at):
			return false
	return true


## 兩個方向分開走，才會貼著家具滑過去。
func _slide(step: Vector2) -> void:
	if can_stand(ground + step):
		place(ground + step)
	elif can_stand(ground + Vector2(step.x, 0)):
		place(ground + Vector2(step.x, 0))
	elif can_stand(ground + Vector2(0, step.y)):
		place(ground + Vector2(0, step.y))


func _show(is_moving: bool = false) -> void:
	var now := "walk" if is_moving else action
	var frame := sheet.frame_at(now, fposmod(_phase, 1.0))
	_figure.region_rect = sheet.region(now, frame, FigureSheet.direction_of(aim))
	_figure.position = -sheet.origin - Vector2(0, lift + sort_ahead)
	if glow != null:
		var cell := Vector2i(
			clampi(int(ground.x / 8.0), 0, glow.get_width() - 1),
			clampi(int(ground.y / 8.0), 0, glow.get_height() - 1)
		)
		var light := glow.get_pixelv(cell) * 1.35
		var tint := Color(light.r + 0.12, light.g + 0.12, light.b + 0.16)
		_figure.modulate = _figure.modulate.lerp(tint, 0.2) if is_moving else tint
	queue_redraw()


func _draw() -> void:
	if lift > 0.0:
		return
	draw_set_transform_matrix(TdActor.GROUND_BASIS)
	draw_circle(Vector2.ZERO, 7.0, Color(0, 0, 0, 0.38))
	draw_set_transform_matrix(Transform2D.IDENTITY)
