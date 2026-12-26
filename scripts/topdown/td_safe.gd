class_name TdSafe
extends TdFind
## 保險箱：打開會引來東西，撐過去裡面的裝備和碎屑就是你的。開之前看得到這一只有什麼脾氣。

enum Twist { PLAIN, LOCKS, OWNER, HOT }
enum Stage { SHUT, STIR, FIGHT, OPEN }

const LOOKS: Array[StringName] = [&"safe", &"safe_locks", &"safe_owner", &"safe_hot"]
const NAMES: Array[String] = ["", "上了兩道鎖", "主人還守著", "會燙手"]
const BRIEFS: Array[String] = [
	"打開會引來東西。撐過去，裡面的都是你的",
	"會多來一波。裡面多一件裝備",
	"守門的會出來，很危險。裡面的裝備比較好",
	"腳下會一直冒圈。裡面的碎屑加倍",
]
## 地上先出現影子，過這麼久才站起來。
const STIR_TIME := 0.9
const OPEN_TIME := 0.7
const HOT_REACH := 44.0

var stage := Stage.SHUT
var twist := Twist.PLAIN
## 還有幾波沒來。
var waves := 0

var _time := 0.0
var _hot_left := 0.0
var _spots: Array[Vector2] = []
## 引來的那些。全部倒下才開。
var _foes: Array[TdEnemy] = []


func look() -> StringName:
	return LOOKS[twist]


func _pick() -> void:
	twist = dice.randi_range(0, 3) as Twist
	if twist == Twist.OWNER:
		tint = Color(0.72, 0.62, 1.0)
	elif twist == Twist.HOT:
		tint = Color(1.0, 0.62, 0.22)


func _make_aura() -> TdAura:
	var made := TdAura.create(tint, 50.0, 100.0)
	made.set_cracks(1.0 if twist == Twist.HOT else 0.35)
	made.smoke = twist == Twist.HOT
	made.bit_size = 0.0
	return made


func is_waiting() -> bool:
	return stage == Stage.SHUT


func title() -> String:
	return "保險箱" if twist == Twist.PLAIN else "保險箱　" + NAMES[twist]


func brief() -> String:
	return BRIEFS[twist]


func use() -> void:
	waves = 3 if twist == Twist.LOCKS else 2
	_foes.clear()
	_hot_left = TdFinds.RULES.hot_every
	_call_wave()


## 「終點就是起點」把怪都收走了：沒打完的不算，影子還沒站起來的也不用站了。
func lock_again() -> void:
	if stage != Stage.OPEN:
		stage = Stage.SHUT
		_foes.clear()
		_spots.clear()
		queue_redraw()


func advance(delta: float) -> void:
	super.advance(delta)
	# 打的時候更亮，打開以後留一點金光。
	aura.wanted = [1.0, 1.4, 1.4, 0.55][stage]
	_time += delta
	match stage:
		Stage.SHUT:
			loop_frame("shut")
		Stage.STIR:
			loop_frame("shake")
			if _time >= STIR_TIME:
				_rise()
		Stage.FIGHT:
			loop_frame("shake")
			_watch(delta)
		Stage.OPEN:
			show_frame("open", minf(_time / OPEN_TIME, 1.0))


func _call_wave() -> void:
	stage = Stage.STIR
	Sounds.play(&"safe_wake")
	_time = 0.0
	waves -= 1
	_spots.clear()
	for index: int in TdFinds.RULES.wave_size:
		var spot := spot_around(70.0, 130.0)
		_spots.append(spot)
		room.effects.hand(spot, 0.1 + 0.08 * index, STIR_TIME, 0.9)
	room.effects.burst(ground, 120.0, 0.7).wear(colors()).shape(TdBurst.Style.SOUND)
	Feel.shake(4.0)


## 影子站起來。最後一波才有這張地圖自己的怪，和守著的主人。
func _rise() -> void:
	stage = Stage.FIGHT
	_time = 0.0
	for index: int in _spots.size():
		var kind := TdEnemy.Kind.SHADE
		if waves == 0 and index == 0 and room.theme.mob != &"":
			kind = TdEnemy.Kind.LOCAL
		elif waves == 0 and index == 1 and twist == Twist.OWNER:
			kind = TdEnemy.Kind.GUARD
		elif index == 2:
			kind = TdEnemy.Kind.BEAST
		_foes.append(room.finds.wake(_spots[index], kind))
	_spots.clear()


func _watch(delta: float) -> void:
	if twist == Twist.HOT:
		_hot_left -= delta
		if _hot_left <= 0.0:
			_hot_left = TdFinds.RULES.hot_every
			_scald()
	if not _foes.any(_is_standing) or (waves > 0 and _time >= TdFinds.RULES.wave_gap):
		if waves > 0:
			_call_wave()
		else:
			_give()


## 倒下的過一會兒就會自己消失，所以要先看還在不在。
func _is_standing(foe: Variant) -> bool:
	return is_instance_valid(foe) and (foe as TdEnemy).is_alive()


## 跟著人走的紅圈，和王的預告同一種。
func _scald() -> void:
	var ring := TdHazard.new()
	ring.ground = room.player.ground
	ring.follow = room.player
	ring.reach = HOT_REACH
	ring.windup = 1.1
	ring.damage = TdFinds.RULES.hot_damage
	room.world.add_child(ring)


func _give() -> void:
	stage = Stage.OPEN
	Sounds.play(&"safe_open")
	_time = 0.0
	var rules := TdFinds.RULES
	var cap := Gear.RULES.tier_cap(room.job.tier)
	var found: Array[GearItem] = []
	# 用自己的骰子，不受場地影響：驚醒重進也是同樣那幾件。
	var luck := RandomNumberGenerator.new()
	luck.seed = hash([dice.seed, twist])
	for index: int in rules.safe_gear + int(twist == Twist.LOCKS):
		var is_rare := twist == Twist.OWNER or luck.randf() < 0.3
		var marks := luck.randi_range(3, 4) if is_rare else luck.randi_range(1, 2)
		found.append(Gear.roll(luck, cap, marks))
	room.lay_loot(found, "safe", spot_around(34.0, 52.0))
	for index: int in rules.safe_shards + (rules.hot_shards if twist == Twist.HOT else 0):
		room.add_shard(spot_around(34.0, 70.0))
	tint = HudArt.GOLD
	aura.tint = tint
	room.lights.flash(ground, tint, 190.0, 3.0, 0.7)
	room.effects.burst(ground, 130.0, 0.6).wear(colors()).shape(TdBurst.Style.SPIKE)
	room.effects.spray(ground, TdSpray.Kind.STAR, 26, colors())
	room.effects.book(ground, TdFlipbook.Kind.RAYS, 230.0, 0.8, tint, 34.0)
	var paper: Array[Color] = [HudArt.PAGE, HudArt.PAGE.darkened(0.2), HudArt.PRINT]
	room.effects.spray(ground, TdSpray.Kind.PAPER, 22, paper)
	Feel.shake(5.0)


func _draw() -> void:
	super._draw()
	# 要站起來的地方先有一灘影子，越來越大。
	var grown := minf(_time / STIR_TIME, 1.0)
	for spot: Vector2 in _spots:
		var at := TdMap.to_screen(spot) - TdMap.to_screen(ground)
		draw_set_transform_matrix(Transform2D(GROUND_BASIS.x, GROUND_BASIS.y, at))
		draw_circle(Vector2.ZERO, 6.0 + 12.0 * grown, Color(0.03, 0.015, 0.06, 0.75))
		draw_arc(Vector2.ZERO, 6.0 + 12.0 * grown, 0.0, TAU, 28, Color(0.6, 0.45, 0.95, 0.8), 1.5)
	draw_set_transform_matrix(Transform2D.IDENTITY)
