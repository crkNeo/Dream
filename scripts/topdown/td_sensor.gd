class_name TdSensor
extends Node2D
## 夢的規則「頭上的燈」：每隔幾秒，主角頭上那盞燈閃一下，然後亮起來。
## 站在光裡不能放技能，提燈揮打和閃避不受影響。走出光圈就好。

const COLD := Color(0.8, 0.94, 1.0)
## 燈掛多高，單位是畫面像素。
const HIGH := 150.0

var player: TdPlayer
## 主角站在櫃台前讀字時不亮。
var finds: TdFinds
var lights: DreamLights
var every := 10.0
var warn := 1.0
var bright := 5.0
var reach := 80.0
var ground := Vector2.ZERO
## 亮著，不是在閃。
var is_on := false

## 主角入夢時站的地方。踏出第一步才開始，先讓人把字看完。
var _start := Vector2.INF
## 離下次閃還有多久；閃了以後是負的。
var _left := 0.0


static func create(from: TdPlayer, theme: DreamTheme, lamps: DreamLights) -> TdSensor:
	var sensor := TdSensor.new()
	sensor.player = from
	sensor.lights = lamps
	sensor.every = theme.light_every
	sensor.warn = theme.light_warn
	sensor.bright = theme.light_time
	sensor.reach = theme.light_reach * TdMap.TILE
	return sensor


func _init() -> void:
	# 光畫在攻擊預告下面，紅色才看得清楚。
	z_index = -2


func _ready() -> void:
	# 贏了和被追的人一起收掉。
	add_to_group(TdChaser.GROUP)
	# 第一盞早一點亮，才知道規則在說什麼。
	_left = every * 0.4


func _exit_tree() -> void:
	player.is_lit = false


func _physics_process(delta: float) -> void:
	if not Feel.is_frozen() and not (finds != null and finds.is_reading()):
		advance(delta)


func advance(delta: float) -> void:
	if not player.is_alive():
		return
	if _start == Vector2.INF:
		_start = player.ground
	if _start != Vector2.ZERO and player.ground.is_equal_approx(_start):
		return
	_start = Vector2.ZERO
	var before := _left
	_left -= delta
	if before > 0.0 and _left <= 0.0:
		_aim_at_player()
	if before > -warn and _left <= -warn:
		is_on = true
		lights.flash(ground, COLD, reach * 2.2, 1.6, 0.5)
	if _left <= -warn - bright:
		is_on = false
		_left = every - warn - bright
	player.is_lit = is_on and player.ground.distance_to(ground) <= reach
	queue_redraw()


func is_warning() -> bool:
	return _left <= 0.0 and not is_on


## 燈就在他頭上，之後不會再移動。
func _aim_at_player() -> void:
	ground = player.ground
	position = TdMap.to_screen(ground).round()
	if player.map != null:
		position.y += player.map.drop_at(ground)


func _draw() -> void:
	if _left > 0.0:
		return
	var power := 1.0
	if not is_on:
		# 燈管要亮不亮。關掉閃光的人看到的是慢慢變亮。
		var part := clampf(-_left / warn, 0.0, 1.0)
		var is_dark := sin(part * part * 34.0) < 0.1
		power = (0.12 if is_dark else 0.6) if Feel.flash_enabled else part * 0.6
	else:
		# 快關的時候變暗，看得出來要結束了。
		power = clampf((_left + warn + bright) / 0.5, 0.25, 1.0)
	draw_set_transform_matrix(TdActor.GROUND_BASIS)
	# 還在閃的時候只有一圈細線，亮了才整片發白，一眼分得出來。
	if is_on:
		draw_circle(Vector2.ZERO, reach, Color(COLD, 0.3 * power))
		draw_circle(Vector2.ZERO, reach * 0.6, Color(COLD, 0.16 * power))
	var edge := Color(COLD, 0.4 + 0.5 * power)
	draw_arc(Vector2.ZERO, reach, 0.0, TAU, 48, edge, 3.0 if is_on else 1.0)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	var wide := reach * 1.38
	var cone := PackedVector2Array([
		Vector2(-22, -HIGH), Vector2(22, -HIGH), Vector2(wide, 0), Vector2(-wide, 0)
	])
	var clear := Color(COLD, 0.02 * power)
	var near := Color(COLD, (0.32 if is_on else 0.12) * power)
	draw_polygon(cone, PackedColorArray([near, near, clear, clear]))
	draw_rect(Rect2(-24, -HIGH - 4.0, 48, 4), Color(COLD, power))
