class_name MobBud
extends TdEnemy
## 花苞：種在原地不會走。張開時往六個方向各噴一道花瓣，站在兩道中間就沒事，下一次會轉一個角度。
## 倒下的地方會長出一小片花。

const LIFE := 120.0
const HARM := 12.0
const NEAR := 210.0
const REACH := 168.0
const HALF := 9.0
const LANES := 6
## 每一次轉多少。不能整除 60 度，才不會老是同一個地方安全。
const TURN := 25.0
const WAIT := 1.0
const REST := 1.5
## 留下的花長到平常的幾成。
const PATCH := 0.6
const PETALS: Array[Color] = [
	Color(0.92, 0.84, 1.0), Color(0.68, 0.52, 0.95), Color(0.42, 0.26, 0.74)
]

## 每一道花瓣：方向和長度。
var _lanes: Array[Vector2] = []
var _turn := INF


func _init() -> void:
	kind = Kind.LOCAL
	max_health = LIFE
	radius = 16.0
	damage = HARM
	attack_range = NEAR
	strike_reach = REACH
	strike_half_angle = PI
	windup_time = WAIT
	strike_time = 0.15
	recover_time = REST
	tall = 74.0


## 根抓著地，推不動、拉不走。
func shift(_motion: Vector2) -> void:
	pass


func _enter(next: State) -> void:
	super._enter(next)
	if next != State.DEAD or not is_inside_tree():
		return
	for node: Node in get_parent().get_children():
		if node is TdRuleFlowers and not node.is_queued_for_deletion():
			(node as TdRuleFlowers).plant(ground, PATCH)


func _follow(_delta: float, _player: TdPlayer) -> void:
	_is_waiting = true


func _approach(_delta: float, target: TdActor) -> void:
	var offset := target.ground - ground
	_is_waiting = true
	if offset != Vector2.ZERO:
		aim = offset.normalized()
	if not target.is_alive() or offset.length() > NEAR or not map.has_sight(ground, target.ground):
		return
	# 第一次有一道正對著人。
	_turn = aim.angle() if _turn == INF else _turn + deg_to_rad(TURN)
	_lanes.clear()
	for index: int in LANES:
		var way := Vector2.from_angle(_turn + TAU * index / LANES)
		var far := radius
		while far < REACH and map.has_sight(ground, ground + way * (far + 8.0)):
			far += 8.0
		_lanes.append(way * far)
	_enter(State.WINDUP)


func _think(delta: float, player: TdPlayer) -> void:
	if state != State.WINDUP:
		super._think(delta, player)
	elif state_time >= windup_time:
		_struck.clear()
		_enter(State.STRIKE)
		_try_strike(player)
		for lane: Vector2 in _lanes:
			_host_room().effects.spray(ground, TdSpray.Kind.PETAL, 9, PETALS, {
				aim = lane.angle(), cone = 0.1, lift = Vector2(6.0, 30.0), rise = Vector2(0.0, 30.0),
				speed = Vector2(lane.length(), lane.length() * 3.0), life = Vector2(0.3, 0.6),
			})


func _reaches(victim: TdActor) -> bool:
	var offset := victim.ground - ground
	return _lanes.any(func(lane: Vector2) -> bool:
		var way := lane.normalized()
		var along := offset.dot(way)
		var is_beside := absf(offset.cross(way)) <= HALF + victim.radius * 0.6
		return is_beside and along >= 0.0 and along <= lane.length() + victim.radius)


# --- 畫面 -----------------------------------------------------------------


## 預告照共用的紅色畫，只是一次六道。
func draw_sector(on: CanvasItem, to_radius: float, _half: float, part: float) -> void:
	var facing := aim
	for lane: Vector2 in _lanes:
		aim = lane.normalized()
		draw_lane(on, minf(to_radius, lane.length()), HALF, part)
	aim = facing
