class_name TdChaser
extends Node2D
## 夢的規則「被追」：有人照主角走過的路跟在後面，永遠慢幾秒。停太久就會被追上。

const GROUP := &"td_chasers"
const TOUCH := 11.0
const MARK_GAP := 0.1
## 地上的腳印隔多遠一個。
const STRIDE := 15.0
## 全黑的人，只有輪廓是冷光。
const EDGE := Vector3(0.5, 0.75, 1.3)
const PRINT := Color(0.03, 0.05, 0.16)

var player: TdPlayer
var delay := 5.0
var harm := 12.0
var ground := Vector2.ZERO
## 主角站在櫃台前讀字時不追。
var finds: TdFinds
## 已經跟上來了，看得到人。
var is_here := false

## 主角入夢時站的地方。踏出第一步才開始跟，先讓人把字看完。
var _start := Vector2.INF
## 主角走過的地方：x、y 是位置，z 是時間。
var _marks: Array[Vector3] = []
var _poses: Array[Rect2] = []
var _clock := 0.0
var _body := Sprite2D.new()
var _floor := Node2D.new()


static func create(from: TdPlayer, theme: DreamTheme, look: ShaderMaterial) -> TdChaser:
	var chaser := TdChaser.new()
	chaser.player = from
	chaser.delay = theme.chase_delay
	chaser.harm = theme.chase_harm
	look.set_shader_parameter("dread", 2.0)
	look.set_shader_parameter("outline_light", EDGE)
	look.set_shader_parameter("edge_light", EDGE * 0.6)
	chaser._body.material = look
	return chaser


func _init() -> void:
	add_to_group(GROUP)
	_body.centered = false
	_body.region_enabled = true
	add_child(_body)
	# 腳印畫在地上，不跟著人移動。
	_floor.top_level = true
	_floor.z_index = -3
	_floor.draw.connect(_draw_floor)
	add_child(_floor)


func _physics_process(delta: float) -> void:
	if not Feel.is_frozen() and not (finds != null and finds.is_reading()):
		advance(delta)


func advance(delta: float) -> void:
	if not player.is_alive():
		return
	if _start == Vector2.INF:
		_start = player.ground
	if _clock == 0.0 and player.ground.is_equal_approx(_start):
		return
	_clock += delta
	if _marks.is_empty() or _clock - _marks[-1].z >= MARK_GAP:
		_marks.append(Vector3(player.ground.x, player.ground.y, _clock))
		_poses.append(player.figure.region_rect if player.figure != null else Rect2())
	_follow()
	_show()
	# 閃避可以穿過去。
	if is_here and not player.is_invulnerable() and _is_touching():
		_catch()


## 走到主角 delay 秒前站的地方。
func _follow() -> void:
	var then := _clock - delay
	is_here = _marks[0].z <= then
	if not is_here:
		return
	while _marks.size() > 1 and _marks[1].z <= then:
		_marks.pop_front()
		_poses.pop_front()
	var from := _marks[0]
	var to := _marks[mini(1, _marks.size() - 1)]
	var share := clampf((then - from.z) / maxf(to.z - from.z, 0.001), 0.0, 1.0)
	ground = Vector2(from.x, from.y).lerp(Vector2(to.x, to.y), share)


func _is_touching() -> bool:
	return ground.distance_to(player.ground) <= player.radius + TOUCH


## 抓到一次就從頭跟起。
func _catch() -> void:
	var hit := HitInfo.new()
	hit.amount = harm
	hit.knockback = 90.0
	var way := (player.ground - ground).normalized()
	_marks.clear()
	_poses.clear()
	is_here = false
	_show()
	player.receive(hit, way if way != Vector2.ZERO else -player.aim)


func _show() -> void:
	_body.visible = is_here
	_floor.queue_redraw()
	if not is_here or player.figure == null:
		return
	position = _spot(ground)
	_body.texture = player.figure.texture
	_body.offset = player.figure.offset
	_body.region_rect = _poses[0]


func _spot(at: Vector2) -> Vector2:
	var drop := player.map.drop_at(at) if player.map != null else 0.0
	return TdMap.to_screen(at).round() + Vector2(0, drop)


## 從他腳下一路到主角這裡的腳印，越靠近他越亮。
func _draw_floor() -> void:
	if _marks.is_empty():
		return
	var last := Vector2(_marks[0].x, _marks[0].y)
	var side := 1.0
	for mark: Vector3 in _marks:
		var at := Vector2(mark.x, mark.y)
		if at.distance_to(last) < STRIDE:
			continue
		var way := (at - last).normalized().orthogonal() * 3.0 * side
		var age := clampf((_clock - mark.z) / delay, 0.0, 1.0)
		var spot := _spot(at + way)
		_floor.draw_rect(Rect2(spot - Vector2(3, 1), Vector2(6, 3)), Color(PRINT, 0.25 + 0.6 * age))
		last = at
		side = -side
