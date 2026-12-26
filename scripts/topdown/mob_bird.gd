class_name MobBird
extends TdEnemy
## 電線鳥：兩隻一起飛到人的兩邊，中間拉著一條電線。電線先變紅，再通電，熄掉之後可以穿過去。
## 打倒一隻，另一隻會摔下來愣住；剩一隻時只會啄人。

enum Wire { COLD, WARN, LIVE }

const LIFE := 58.0
const PECK := 8.0
## 電到是啄一下的幾倍痛。
const SHOCK := 1.5
const PECK_WAIT := 0.5
const PECK_REST := 1.1
const PAIR_GAP := 260.0
## 熄多久、變紅多久、通電多久。
const REST := 1.5
const WARN := 0.8
const LIVE := 1.1
## 電線多長以內才通得了電。
const SHORTEST := 46.0
const LONGEST := 260.0
const HALF := 8.0
## 停在離人多遠的兩邊，站不下就近一點。
const SPANS: Array[float] = [92.0, 70.0, 48.0, 28.0]
## 每通一次電，換一個方向拉。
const TURN := 55.0
const FALL_TIME := 2.0
## 站好了卻拉不起電線，過這麼久換一個方向。
const RETHINK := 1.0
const NEW_ANGLE := 60.0
## 三個方向都拉不起來，就先各自啄人這麼久。
const TRIES := 3
const PECK_FOR := 5.0
const DAZE := 0.45
const BODY := Color(0.05, 0.04, 0.09)
const SHEEN := Color(0.5, 0.5, 0.68)
const HOT := Color(1.0, 0.36, 0.26)
const SPARK := Color(0.72, 0.96, 1.0)

var mate: MobBird
## 只有領頭的那隻記這些。
var wire := Wire.COLD
var wire_time := 0.0

var _axis := Vector2.ZERO
## 拉不起電線多久了、試過幾個方向。
var _stuck := 0.0
var _tries := 0
var _is_lead := false
var _is_fallen := false
var _floor := Node2D.new()
var _line := Node2D.new()


func _init() -> void:
	kind = Kind.LOCAL
	max_health = LIFE
	radius = 13.0
	move_speed = 124.0
	damage = PECK
	attack_range = 38.0
	strike_reach = 54.0
	windup_time = PECK_WAIT
	recover_time = PECK_REST
	stagger_time = DAZE
	tall = 42.0
	_floor.z_index = -1
	_floor.material = TdWarning.paint()
	_line.z_index = 1
	_floor.draw.connect(_draw_floor)
	_line.draw.connect(_draw_line)
	add_child(_floor)
	add_child(_line)


func _exit_tree() -> void:
	_part()


func tick(delta: float) -> void:
	if mate == null and state in [State.SLEEP, State.APPROACH] and _axis == Vector2.ZERO:
		_find_mate()
	super.tick(delta)
	_floor.queue_redraw()
	_line.queue_redraw()


func show_frame(new_action: String, progress: float) -> void:
	var lead := self if _is_lead else mate
	if _is_fallen and new_action == "stagger":
		super.show_frame("fall", progress)
	elif lead != null and lead.wire != Wire.COLD and state == State.APPROACH:
		# 抓緊電線的樣子。
		var is_live := lead.wire == Wire.LIVE
		var spent := lead.wire_time / (LIVE if is_live else lead._warn_time())
		super.show_frame("strike" if is_live else "windup", spent)
	else:
		super.show_frame(new_action, progress)


func _enter(next: State) -> void:
	super._enter(next)
	if next != State.STAGGER:
		_is_fallen = false
		stagger_time = DAZE
	if next == State.DEAD and mate != null:
		var other := mate
		_part()
		other._fall()


func _can_be_staggered() -> bool:
	return super._can_be_staggered() and not _is_fallen


## 找最近、還沒有伴的那一隻。
func _find_mate() -> void:
	var best: MobBird = null
	for node: Node in get_tree().get_nodes_in_group("td_enemies"):
		var other := node as MobBird
		if other == null or other == self or other.mate != null or not other.is_alive():
			continue
		if other._axis != Vector2.ZERO or other.ground.distance_to(ground) > PAIR_GAP:
			continue
		if best == null or other.ground.distance_to(ground) < best.ground.distance_to(ground):
			best = other
	if best == null:
		return
	mate = best
	best.mate = self
	_is_lead = true
	var offset := best.ground - ground
	_axis = offset.normalized() if offset != Vector2.ZERO else Vector2.RIGHT
	best._axis = _axis


## 拆夥。記得拉過電線，就不會再去找別的伴。
func _part() -> void:
	for bird: MobBird in [self, mate]:
		if bird != null:
			bird.mate = null
			bird._is_lead = false
			bird.wire = Wire.COLD
			bird.wire_time = 0.0


## 另一頭沒人拉了，連著電線一起摔下來。
func _fall() -> void:
	if not is_alive():
		return
	_is_fallen = true
	stagger_time = FALL_TIME
	_struck.clear()
	_enter(State.STAGGER)


func _think(delta: float, player: TdPlayer) -> void:
	if mate != null and state == State.SLEEP and mate.state != State.SLEEP:
		_enter(State.APPROACH)
	if _is_lead:
		_tick_wire(delta, player)
	super._think(delta, player)


func _approach(delta: float, target: TdActor) -> void:
	var lead := self if _is_lead or mate == null else mate
	if mate == null or lead._tries >= TRIES or is_charmed() or mate.is_charmed() \
			or not target is TdPlayer:
		_is_waiting = false
		super._approach(delta, target)
		return
	var offset := target.ground - ground
	if offset != Vector2.ZERO:
		aim = offset.normalized()
	var spot := _perch(target.ground, lead._axis * (-1.0 if _is_lead else 1.0))
	_is_waiting = lead.wire != Wire.COLD or ground.distance_to(spot) < 5.0
	if _is_waiting:
		return
	var way := (spot - ground).normalized()
	if not _has_wide_line(spot):
		way = map.path_direction(ground)
	var step := (way * move_speed * delta).limit_length(ground.distance_to(spot))
	_walk_phase += step.length() / 34.0
	shift(step)


## 人的這一側，最遠站得下的地方。
func _perch(around: Vector2, way: Vector2) -> Vector2:
	for far: float in SPANS:
		var spot := around + way * far
		if map.fits(spot, wall_radius()) and map.has_line(around, spot):
			return spot
	return around


func _tick_wire(delta: float, player: TdPlayer) -> void:
	if not _is_tight(player):
		wire = Wire.COLD
		wire_time = 0.0
		_try_elsewhere(delta, player.ground)
		return
	_stuck = 0.0
	wire_time += delta
	match wire:
		Wire.COLD:
			if wire_time >= REST * recover_time / PECK_REST:
				_switch(Wire.WARN)
		Wire.WARN:
			if wire_time >= _warn_time():
				_struck.clear()
				_switch(Wire.LIVE)
				var middle := (ground + mate.ground) * 0.5
				_host_room().lights.flash(middle, SPARK, 170.0, 1.6, LIVE)
		Wire.LIVE:
			if wire_time >= LIVE:
				_switch(Wire.COLD)
				_axis = _axis.rotated(deg_to_rad(TURN))
			else:
				_try_strike(player)


## 窄路上兩邊站不下：換個方向拉，都不行就先各自啄人，不會停在人身上什麼都不做。
func _try_elsewhere(delta: float, around: Vector2) -> void:
	var is_flying := state == State.APPROACH and mate.state == State.APPROACH
	if _tries < TRIES and (not is_flying or ground.distance_to(around) > LONGEST):
		return
	# 還在飛過去的時候算慢一點。
	_stuck += delta if _tries >= TRIES or (_is_waiting and mate._is_waiting) else delta * 0.5
	if _tries >= TRIES:
		if _stuck >= PECK_FOR:
			_tries = 0
			_stuck = 0.0
	elif _stuck >= RETHINK or not _has_room(around):
		_stuck = 0.0
		_tries += 1
		_axis = _axis.rotated(deg_to_rad(NEW_ANGLE))


## 照現在的方向，兩邊站得下、電線也夠長。
func _has_room(around: Vector2) -> bool:
	return _perch(around, _axis).distance_to(_perch(around, -_axis)) >= SHORTEST


## 啄人的預告變長變短，電線的也跟著變。
func _warn_time() -> float:
	return WARN * windup_time / PECK_WAIT


func _switch(next: Wire) -> void:
	wire = next
	wire_time = 0.0


## 兩隻都好好的、中間沒有牆，才通得了電。打斷其中一隻，電就斷了。
func _is_tight(player: TdPlayer) -> bool:
	for bird: MobBird in [self, mate]:
		if bird.state != State.APPROACH or bird.is_charmed():
			return false
	var gap := ground.distance_to(mate.ground)
	var is_near := gap >= SHORTEST and gap <= LONGEST
	return is_near and player.is_alive() and map.has_sight(ground, mate.ground)


## 通電時看有沒有碰到電線，不通電時照平常啄人。
func _reaches(victim: TdActor) -> bool:
	if wire != Wire.LIVE:
		return super._reaches(victim)
	var near := Geometry2D.get_closest_point_to_segment(victim.ground, ground, mate.ground)
	return near.distance_to(victim.ground) <= HALF + victim.radius * 0.6


func _strike(victim: TdActor, player: TdPlayer) -> void:
	var plain := damage
	if wire == Wire.LIVE:
		damage *= SHOCK
	super._strike(victim, player)
	damage = plain


# --- 畫面 -----------------------------------------------------------------


## 地上的紅線和別的攻擊一樣，慢慢填滿，填滿就是通電。
func _draw_floor() -> void:
	if not _is_lead or wire == Wire.COLD:
		return
	var offset := mate.ground - ground
	var part := 1.0 if wire == Wire.LIVE else wire_time / _warn_time()
	_floor.draw_set_transform_matrix(GROUND_BASIS)
	TdWarning.lane(_floor, offset.length(), HALF, offset.normalized(), part)
	_floor.draw_set_transform_matrix(Transform2D.IDENTITY)


func _draw_line() -> void:
	if not _is_lead:
		return
	var from := _mark_on_sheet()
	var to := mate._mark_on_sheet() + mate.position - position
	var sag := minf(from.distance_to(to) * 0.08, 12.0) * (0.3 if wire == Wire.LIVE else 1.0)
	var steps := maxi(int(from.distance_to(to) / 7.0), 2)
	var points := PackedVector2Array()
	for index: int in steps + 1:
		var part := float(index) / steps
		var at := from.lerp(to, part) + Vector2(0, sin(part * PI) * sag)
		if wire == Wire.LIVE and index > 0 and index < steps:
			at.y += sin(index * 2.4 + floorf(_clock * 24.0) * 1.9) * 4.0
		points.append(at.round())
	_line.draw_polyline(points, BODY, 4.0)
	match wire:
		Wire.COLD:
			_line.draw_polyline(points, SHEEN, 1.0)
		Wire.WARN:
			var beat := 0.6 + 0.4 * sin(wire_time * 26.0)
			_line.draw_polyline(points, Color(HOT, beat), 2.0)
		Wire.LIVE:
			_line.draw_polyline(points, SPARK, 2.0)
			for index: int in range(1, points.size(), 3):
				var jump := Vector2(0, -3.0 - 4.0 * absf(sin(_clock * 31.0 + index)))
				_line.draw_line(points[index], points[index] + jump, Color.WHITE, 1.0)
