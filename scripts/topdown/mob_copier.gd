class_name MobCopier
extends TdKeeper
## 影印機：和撐傘的一樣躲在同伴後面，只是牠不給護盾，是把離牠最近的同伴多印一份。
## 掃到一半打斷牠、或先打倒原稿，就印不成。機器倒了，印出來的一起散掉。

const LIFE := 100.0
const HARM := 10.0
const TONGUE := 78.0
const TONGUE_HALF := 20.0
const EVERY := 7.0
const FIRST := 2.0
const COPIES := 2
## 印出來的體力是原稿的幾成。
const SHARE := 0.3
## 褪色的藍影子，看得出不是真的那一隻。
const FADED := Color(0.55, 0.72, 1.0, 0.62)
const BEAM := Color(0.8, 1.0, 0.95)
const SIDES := 8

var _copies: Array[TdEnemy] = []
## 正在掃誰。
var _source: TdEnemy
var _beam := Node2D.new()


func _init() -> void:
	make_keeper()
	kind = Kind.LOCAL
	max_health = LIFE
	radius = 13.0
	damage = HARM
	attack_range = 60.0
	strike_reach = TONGUE
	strike_half_angle = deg_to_rad(TONGUE_HALF)
	tall = 48.0
	_cast_left = FIRST
	_beam.z_index = 1
	_beam.draw.connect(_draw_beam)
	add_child(_beam)


func tick(delta: float) -> void:
	super.tick(delta)
	_beam.queue_redraw()


func _enter(next: State) -> void:
	super._enter(next)
	if next == State.WINDUP:
		_source = _needy()[0] if _is_casting else null


func _try_strike(player: TdPlayer) -> void:
	if not _is_casting:
		super._try_strike(player)
	elif _cast_left <= 0.0 and _source != null:
		_cast_left = EVERY
		if is_instance_valid(_source) and _source.is_alive():
			_copy(_source)


## 可以印的同伴，近的排前面。已經印滿就沒有。印出來的不能再印，守門的太大印不了。
func _needy() -> Array[TdEnemy]:
	_copies = _copies.filter(func(copy: Variant) -> bool:
		return is_instance_valid(copy) and (copy as TdEnemy).is_alive())
	if _copies.size() >= COPIES:
		return []
	var found := _friends().filter(func(friend: TdEnemy) -> bool:
		return not friend.is_guard and not friend.has_meta(&"copy"))
	found.sort_custom(func(one: TdEnemy, other: TdEnemy) -> bool:
		return one.ground.distance_to(ground) < other.ground.distance_to(ground))
	return found


func _copy(friend: TdEnemy) -> void:
	var room := _host_room()
	var copy := room.spawn_enemy(_spot_beside(friend), friend.kind)
	copy.max_health *= SHARE
	copy.health = copy.max_health
	# 沒有掉落用的編號，所以不會掉東西。
	copy.set_meta(&"copy", true)
	copy.figure.modulate = FADED
	copy._enter(State.APPROACH)
	_copies.append(copy)
	room.effects.burst(copy.ground, 44.0, 0.4).shape(TdBurst.Style.SHARD) \
		.paint(FADED.darkened(0.6), FADED, BEAM)


func _spot_beside(friend: TdEnemy) -> Vector2:
	for index: int in SIDES:
		var way := aim.orthogonal().rotated(TAU * index / SIDES)
		var at := friend.ground + way * (friend.radius * 2.0 + 10.0)
		if map.fits(at, friend.wall_radius()) and map.has_line(friend.ground, at):
			return at
	return friend.ground


## 倒下或倒戈，印出來的都散掉。不算打倒，不會再觸發什麼。
func _let_go() -> void:
	for copy: Variant in _copies:
		if is_instance_valid(copy) and (copy as TdEnemy).is_alive():
			(copy as TdEnemy).health = 0.0
			(copy as TdEnemy)._enter(State.DEAD)
	_copies.clear()


## 從蓋子底下照出來的一片光，和一條從頭掃到腳的亮線。
func _draw_beam() -> void:
	if state != State.WINDUP or not is_instance_valid(_source):
		return
	var part := warning_progress()
	var foot := _source.position - position
	var wide := _source.radius + 7.0
	var top := foot - Vector2(0, _source.tall + 6.0)
	var from := Vector2(0, -tall * 0.6)
	var y := roundf(lerpf(top.y, foot.y, part))
	var glow := Color(BEAM, 0.12 + 0.1 * part)
	var left := Vector2(foot.x - wide, y)
	var right := Vector2(foot.x + wide, y)
	if absf((left - from).cross(right - from)) > 1.0:
		_beam.draw_colored_polygon(PackedVector2Array([from, left, right]), glow)
	_beam.draw_rect(Rect2(foot.x - wide, top.y, wide * 2.0, y - top.y), glow)
	_beam.draw_rect(Rect2(foot.x - wide, y - 1.0, wide * 2.0, 3.0), BEAM)
