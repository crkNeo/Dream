class_name TdRule
extends Node2D
## 夢的規則共用：主角踏出第一步才開始算，每隔幾秒來一次，贏了就一起收掉。

var room: TdRoom
var every := 8.0

var _start := Vector2.INF
var _left := 0.0
var _clock := 0.0


## 照這張地圖的設定，把有的規則都放進場上。
static func begin(host: TdRoom, look: ShaderMaterial) -> void:
	var theme := host.theme
	host.player.drag = 0.0
	if theme.chase_delay > 0.0:
		var chaser := TdChaser.create(host.player, theme, look)
		chaser.finds = host.finds
		host.world.add_child(chaser)
	if theme.light_every > 0.0:
		var sensor := TdSensor.create(host.player, theme, host.lights)
		sensor.finds = host.finds
		host.world.add_child(sensor)
	_put(host, TdRuleFlowers, theme.grows_every)
	_put(host, TdRuleForetold, theme.foretells_every)
	_put(host, TdRuleBoards, theme.drops_every)
	_put(host, TdRuleHeadlights, theme.headlights_every)


static func _put(host: TdRoom, kind: GDScript, seconds: float) -> void:
	if seconds <= 0.0:
		return
	var rule := kind.new() as TdRule
	rule.room = host
	rule.every = seconds
	# 第一次早一點來，才知道規則在說什麼。
	rule._left = seconds * 0.4
	host.world.add_child(rule)


func _init() -> void:
	z_index = -3
	add_to_group(TdChaser.GROUP)


func _physics_process(delta: float) -> void:
	if not Feel.is_frozen() and not room.finds.is_reading():
		advance(delta)


func advance(delta: float) -> void:
	var player := room.player
	if not player.is_alive() or player.is_hushed:
		return
	if _start == Vector2.INF:
		_start = player.ground
	if _start != Vector2.ZERO and player.ground.is_equal_approx(_start):
		return
	_start = Vector2.ZERO
	_clock += delta
	_left -= delta
	if _left <= 0.0:
		_left += every
		_come()
	_tick(delta)
	queue_redraw()


## 時間到了。
func _come() -> void:
	pass


func _tick(_delta: float) -> void:
	pass


## 地上放一個會打人的預告。
func _mark(shape: TdHazard.Shape, at: Vector2, reach: float, harm: float, wait: float) -> TdHazard:
	var mark := TdHazard.new()
	mark.shape = shape
	mark.ground = at
	mark.position = TdMap.to_screen(at).round()
	mark.reach = reach
	mark.damage = harm
	mark.windup = wait
	mark.knockback = 60.0
	room.world.add_child(mark)
	return mark


func _spot(at: Vector2) -> Vector2:
	return TdMap.to_screen(at).round() + Vector2(0, room.map.drop_at(at))
