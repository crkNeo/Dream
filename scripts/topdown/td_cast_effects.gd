class_name TdCastEffects
extends RefCounted
## 每一招自己的一套：起手的記號、出手、打中、觸發。還有閃避、受傷、撿到東西、怪出手。
## 這裡自己接主角和怪的訊號，招式的檔案不用知道畫面長什麼樣。

## 每一招的顏色，依序是亮、中、暗。都避開紅色。揮打用 lantern，傷害沒寫是哪一招的也算它。
const PAINT: Dictionary[StringName, Array] = {
	&"lantern": [Color(1.0, 0.95, 0.74), Color(1.0, 0.7, 0.28), Color(0.55, 0.3, 0.66)],
	&"ticket": [Color(1.0, 0.95, 0.82), Color(0.42, 0.95, 0.84), Color(0.12, 0.46, 0.48)],
	&"bell": [Color(1.0, 0.95, 0.72), Color(1.0, 0.76, 0.3), Color(0.56, 0.36, 0.12)],
	&"stamp": [Color(0.88, 0.94, 1.0), Color(0.36, 0.55, 1.0), Color(0.12, 0.18, 0.66)],
	&"teeth": [Color(1.0, 0.97, 0.84), Color(0.96, 0.8, 0.5), Color(0.52, 0.34, 0.92)],
	&"shadow": [Color(0.85, 0.68, 1.0), Color(0.55, 0.3, 0.95), Color(0.17, 0.08, 0.36)],
	&"chase": [Color(0.98, 0.9, 1.0), Color(0.72, 0.42, 1.0), Color(0.34, 0.14, 0.7)],
	&"whisper": [Color(1.0, 0.86, 0.94), Color(1.0, 0.48, 0.76), Color(0.6, 0.14, 0.54)],
	&"alarm": [Color(1.0, 1.0, 0.95), Color(0.72, 0.88, 0.98), Color(0.3, 0.4, 0.58)],
	&"bus": [Color(1.0, 0.95, 0.72), Color(0.4, 0.88, 0.8), Color(0.12, 0.36, 0.42)],
	&"blast": [Color(0.96, 1.0, 0.9), Color(0.48, 0.95, 0.64), Color(0.1, 0.42, 0.28)],
}
## 打中時掉出來的是什麼、幾片。揮打不掉東西，形狀在 td_strike.gd。
const MATTER: Dictionary[StringName, Vector2i] = {
	&"ticket": Vector2i(TdSpray.Kind.PAPER, 7),
	&"bell": Vector2i(TdSpray.Kind.STAR, 4),
	&"stamp": Vector2i(TdSpray.Kind.DROP, 12),
	&"teeth": Vector2i(TdSpray.Kind.GLASS, 6),
	&"shadow": Vector2i(TdSpray.Kind.SMOKE, 5),
	&"chase": Vector2i(TdSpray.Kind.PETAL, 7),
	&"whisper": Vector2i(TdSpray.Kind.PETAL, 7),
	&"alarm": Vector2i(TdSpray.Kind.STAR, 4),
	&"bus": Vector2i(TdSpray.Kind.PAPER, 6),
	&"blast": Vector2i(TdSpray.Kind.CHUNK, 6),
}
## 撿到裝備的聲音，照稀有度。
const GOT: Array[StringName] = [&"loot", &"loot", &"loot_good", &"legend"]
## 走多遠響一步。
const PACE := 38.0
const BRAND: Array[Color] = [Color(1.0, 0.95, 0.72), Color(1.0, 0.7, 0.24), Color(0.5, 0.26, 0.6)]
const MINT: Array[Color] = [Color(0.94, 1.0, 0.98), Color(0.5, 0.95, 0.84), Color(0.2, 0.44, 0.7)]
const COLD: Array[Color] = [Color(0.95, 0.97, 1.0), Color(0.62, 0.7, 1.0), Color(0.3, 0.26, 0.66)]
const YELLOW: Array[Color] = [Color(1.0, 0.98, 0.8), Color(1.0, 0.86, 0.3), Color(0.6, 0.46, 0.14)]
## 怪揮爪子：骨頭一樣的灰紫色。
const CLAW: Array[Color] = [Color(0.95, 0.93, 1.0), Color(0.62, 0.55, 0.95), Color(0.2, 0.13, 0.42)]

var fx: TdEffects

var _hero: TdPlayer
var _was := TdPlayer.State.FREE
var _beat := 0
## 這次閃避已經閃過一下了，同一次只慶祝一次。
var _has_slipped := false
var _last_hit: HitInfo
## 上一次響腳步的地方。
var _trod := Vector2.ZERO
var _last_target: TdActor
## 正在衝撞的怪，一路留殘影。
var _chargers: Array[TdEnemy] = []
## 飛在半路上的當票、燈泡、公車，和上一次看到它們在哪。
var _flying: Dictionary[Node2D, Vector2] = {}
var _turned: Array[Node2D] = []


func _init(effects: TdEffects) -> void:
	fx = effects


func watch(world: Node2D) -> void:
	_hero = world.get_node("Player") as TdPlayer
	_hero.skill_used.connect(_on_used)
	_hero.skill_released.connect(_on_released)
	_hero.attack_landed.connect(func(target: TdActor, hit: HitInfo, _push: Vector2) -> void:
		_last_hit = hit
		_last_target = target)
	_hero.dodged_attack.connect(_on_slipped)
	_hero.damaged.connect(_on_hurt)
	_hero.guarded.connect(_on_guarded)
	world.child_entered_tree.connect(_on_newcomer)
	world.child_exiting_tree.connect(_on_leaving)


## 換地圖：手上記著的都不算了。
func forget() -> void:
	_chargers.clear()
	_flying.clear()
	_turned.clear()
	_last_hit = null
	_last_target = null


func paint(id: StringName) -> Array[Color]:
	var found: Array[Color] = []
	found.assign(PAINT.get(id, PAINT[&"lantern"]))
	return found


## 看主角和衝撞的怪動到哪裡了。
func tick() -> void:
	if _hero == null:
		return
	_beat += 1
	if _hero.state != _was:
		if _hero.state == TdPlayer.State.DODGE:
			_on_dodge()
		elif _hero.state == TdPlayer.State.DOWN:
			Sounds.play(&"down")
		elif _was == TdPlayer.State.DODGE and _hero.state == TdPlayer.State.FREE:
			_on_landed()
		_was = _hero.state
	if _hero.state == TdPlayer.State.DODGE:
		_streak(_hero, COLD if _beat % 2 == 0 else paint(&"lantern"), 2)
	_tread()
	_follow_flying()
	for index: int in range(_chargers.size() - 1, -1, -1):
		var foe := _chargers[index]
		if not is_instance_valid(foe) or foe.state != TdEnemy.State.STRIKE:
			_chargers.remove_at(index)
			continue
		_streak(foe, CLAW, 2)
		if _beat % 3 == 0:
			fx.ghost(foe, foe.figure.material.duplicate() as ShaderMaterial, Color(CLAW[1], 1.2))
		if _beat % 4 == 0:
			fx.dust(foe.ground - foe.aim * 8.0, 4)


## 腳步聲：走過一步的距離響一下。室外的地是軟的。
func _tread() -> void:
	var moved := _hero.ground.distance_to(_trod)
	if moved < PACE or _hero.state != TdPlayer.State.FREE:
		return
	_trod = _hero.ground
	# 一下子換了很遠是傳過去的，不是走的。
	if moved < PACE * 2.0:
		Sounds.play(&"step_soft" if TdMusic.is_soft() else &"step")


## 飛出去的東西沿路掉一點自己的光。
func _follow_flying() -> void:
	for thing: Node2D in _flying.keys():
		var before := _flying[thing]
		var now := thing.position
		_flying[thing] = now
		if now == before or before == Vector2.INF:
			continue
		var bus := thing as TdRideBus
		var colors := paint(&"bus" if bus != null else (&"teeth" if thing is TdBulb else &"ticket"))
		var at := TdMap.to_ground(now)
		var spark := fx.add_spark(at, colors[_beat % 2], randf_range(0.2, 0.5))
		spark.lift = 3.0 if bus != null else 18.0
		spark.speed = Vector2.from_angle(randf() * TAU) * 22.0
		if bus == null:
			continue
		if _beat % 3 == 0:
			fx.dust(at, 4)
		if _beat % 5 == 0:
			fx.spray(at, TdSpray.Kind.PAPER, 2, colors, {speed = Vector2(10.0, 70.0)})
		if bus.is_back and not thing in _turned:
			_turned.append(thing)
			fx.pawn.turn_bus(at, bus.heading)


## 身體兩側往後拉的光絲。
func _streak(actor: TdActor, colors: Array[Color], amount: int) -> void:
	for index: int in amount:
		var side := actor.aim.orthogonal() * randf_range(-9.0, 9.0)
		var spark := fx.add_spark(actor.ground + side, colors[index % 2], randf_range(0.12, 0.3))
		spark.speed = -actor.aim * randf_range(120.0, 260.0)
		spark.lift = randf_range(4.0, 34.0)
		spark.fall = 0.0


# --- 主角 -----------------------------------------------------------------


## 揮出去的那一刻。第三下砸在地上，地面跟著裂、跟著亮。
func swing(actor: TdActor, step: AttackStep, half_angle: float) -> void:
	Sounds.play(&"swing_big" if step.staggers else &"swing")
	var gold := paint(&"lantern")
	var way := actor.aim
	actor.squash(Vector2(-0.10, 0.10) if step.staggers else Vector2(0.07, -0.05))
	# 燈油甩出去，順著揮的方向。
	var drops := 7 if step.staggers else 4
	fx.spray(actor.ground + way * step.reach * 0.55, TdSpray.Kind.SPARK, drops, gold, {
		aim = way.angle(), cone = half_angle * 0.7, spread = step.reach * 0.3,
		speed = Vector2(60.0, 260.0), lift = Vector2(8.0, 26.0), rise = Vector2(10.0, 90.0),
	})
	if not step.staggers:
		return
	if actor == _hero:
		fx.ghost(actor, _shade_of(actor), Color(1.0, 0.72, 0.34, 1.2))
	var spot := actor.ground + way * step.reach * 0.62
	var crack := TdCrack.new()
	crack.colors = gold
	crack.position = fx.spot_of(spot)
	fx.place(crack)
	fx.spray(spot, TdSpray.Kind.CHUNK, 6, TdEffects.EARTH, {
		speed = Vector2(30.0, 130.0), rise = Vector2(90.0, 190.0), lift = Vector2(0.0, 4.0),
	})
	Feel.push(TdMap.to_screen(way), 4.0)


## 起手：地上亮起這一招的記號，光往手上收。
func _on_used(skill: Skill) -> void:
	var id := skill.data.id
	var colors := paint(id)
	_hero.squash(Vector2(0.09, -0.08))
	_mark(id, _hero.ground, colors, 0.36, skill.data.reach * TdMap.TILE)
	if id in _hero.branded:
		_mark(&"brand", _hero.ground, BRAND, 0.8, 30.0)
		fx.spray(_hero.ground, TdSpray.Kind.PETAL, 12, BRAND, {
			spread = 30.0, speed = Vector2(2.0, 16.0), rise = Vector2(30.0, 80.0), fall = -20.0,
			size = Vector2(2.0, 4.0), life = Vector2(0.5, 1.0), stagger = 0.3, glow = 0.8,
		})
	for index: int in 10:
		var way := Vector2.from_angle(TAU * index / 10.0 + randf_range(-0.2, 0.2))
		var spark := fx.add_spark(_hero.ground + way * 34.0, colors[index % 2], 0.2)
		spark.speed = -way * 190.0
		spark.lift = randf_range(4.0, 34.0)
		spark.rise = (18.0 - spark.lift) * 5.0
		spark.fall = 0.0


## 放出去的那一刻。飛出去和落地的樣子各招自己有，這裡只管手上那一下。
func _on_released(skill: Skill) -> void:
	var id := skill.data.id
	var colors := paint(id)
	var way := _hero.aim
	if skill.is_triggered:
		_on_triggered(skill, colors)
		return
	_hero.squash(Vector2(-0.10, 0.12))
	if id != &"chase":
		fx.flare(_hero.ground + way * 12.0, way, 20.0, colors[1], false, 22.0)
	if skill.is_echo:
		# 連發重放：身後補一個慢半拍的自己。
		fx.ghost(_hero, _shade_of(_hero), Color(colors[1], 1.4))
		fx.burst(_hero.ground, 34.0, 0.3).shape(TdBurst.Style.SOUND).wear(colors)
	var ahead := {
		aim = way.angle(), cone = 0.5, speed = Vector2(80.0, 260.0), lift = Vector2(14.0, 28.0),
	}
	match id:
		&"draw":
			Sounds.play(&"draw_roll")
		&"ticket":
			Sounds.play(&"ticket_go")
			fx.spray(_hero.ground + way * 10.0, TdSpray.Kind.PAPER, 9, colors, ahead)
			fx.spray(_hero.ground + way * 10.0, TdSpray.Kind.SPARK, 12, colors, ahead)
		&"stamp":
			# 墨先從腳下往上衝，再從天上砸下來。
			fx.spray(_hero.ground, TdSpray.Kind.DROP, 16, colors, {
				speed = Vector2(4.0, 40.0), rise = Vector2(120.0, 260.0), glow = 0.5,
			})
		&"bus":
			fx.pawn.depart(_hero.ground, way)
		&"alarm":
			fx.dust(_hero.ground + way * SkillAlarm.AHEAD, 12)


## 觸發輔助放的：頭上閃一顆寶石，一條線牽到地上的記號，看得出不是自己按的。
func _on_triggered(skill: Skill, colors: Array[Color]) -> void:
	Sounds.play(&"trigger")
	_mark(skill.data.id, _hero.ground, colors, 0.4, skill.data.reach * TdMap.TILE)
	fx.flare(_hero.ground, Vector2(1, -1), 26.0, colors[1], true, 62.0)
	fx.spray(_hero.ground, TdSpray.Kind.STAR, 6, colors, {
		lift = Vector2(52.0, 66.0), speed = Vector2(10.0, 60.0), rise = Vector2(-10.0, 30.0),
		life = Vector2(0.3, 0.6),
	})


func _mark(
	kind: StringName, at: Vector2, colors: Array[Color], seconds: float, reach: float
) -> TdCharge:
	var mark := TdCharge.new()
	mark.kind = kind
	mark.pale = colors[0]
	mark.tint = colors[1]
	mark.aim = _hero.aim
	mark.life = seconds
	mark.reach = reach
	mark.position = fx.spot_of(at)
	fx.place(mark)
	return mark


## 王露出破綻時腳下的金圈，由 td_step_effects.gd 用。
func weak_ring(at: Vector2, reach: float, seconds: float) -> TdCharge:
	return _mark(&"weak", at, BRAND, seconds, reach)


## 打中：亮一顆星，掉出那一招的東西，敵人的輪廓跟著亮一下。
func impact(at: Vector2, push: Vector2, is_crit: bool) -> void:
	Sounds.play(&"crit" if is_crit else &"hit")
	var id := _last_hit.look if _last_hit != null else &""
	var is_heavy := _last_hit != null and _last_hit.staggers
	id = id if PAINT.has(id) else &"lantern"
	var colors := paint(id)
	var is_big := is_crit or is_heavy
	if is_instance_valid(_last_target):
		_last_target.shine(colors[1])
		_last_target.squash(Vector2(0.16, -0.14) if is_big else Vector2(0.10, -0.08))
	if id == &"lantern":
		_strike(at, push, colors, is_big)
		if is_crit:
			Feel.push(TdMap.to_screen(push), 2.5)
		return
	var matter := MATTER[id]
	fx.flare(at - push * 4.0, push, 36.0 if is_big else 23.0, colors[1], is_big)
	var ahead := {
		aim = push.angle(), cone = 0.95, lift = Vector2(12.0, 28.0), rise = Vector2(20.0, 120.0),
		speed = Vector2(50.0, 280.0 if is_big else 190.0),
	}
	fx.spray(at, TdSpray.Kind.SPARK, 20 if is_big else 11, colors, ahead)
	fx.spray(at, matter.x as TdSpray.Kind, matter.y * (2 if is_big else 1), colors, ahead)
	if is_crit:
		fx.book(at, TdFlipbook.Kind.RAYS, 104.0, 0.42, colors[1], 24.0)
		fx.spray(at, TdSpray.Kind.STAR, 6, [Color.WHITE, BRAND[0], colors[1]], {
			speed = Vector2(30.0, 110.0), lift = Vector2(16.0, 34.0), life = Vector2(0.35, 0.7),
		})
		Feel.push(TdMap.to_screen(push), 2.5)
	var glow := 116.0 if is_big else 84.0
	fx.lights.flash(at, colors[1], glow, 1.0, 0.13)


## 揮打打中：形狀靠一顆實心的星，火花只有幾條。
func _strike(at: Vector2, push: Vector2, colors: Array[Color], is_big: bool) -> void:
	var star := TdStrike.new()
	star.way = TdMap.to_screen(push).normalized() if push != Vector2.ZERO else Vector2.RIGHT
	star.size = 30.0 if is_big else 19.0
	star.colors = colors
	star.is_big = is_big
	star.position = fx.spot_of(at) - Vector2(0, 20)
	fx.place(star)
	fx.spray(at, TdSpray.Kind.SPARK, 8 if is_big else 4, colors, {
		aim = push.angle(), cone = 0.7, lift = Vector2(14.0, 26.0), rise = Vector2(20.0, 110.0),
		speed = Vector2(120.0, 300.0), size = Vector2(1.5, 2.5),
	})
	fx.lights.flash(at, colors[1], 100.0 if is_big else 70.0, 0.75, 0.13)


# --- 閃避、受傷、撿東西 ---------------------------------------------------


func _on_dodge() -> void:
	Sounds.play(&"dodge")
	_has_slipped = false
	_hero.squash(Vector2(0.16, -0.14))
	fx.dust(_hero.ground, 9)
	fx.burst(_hero.ground, 40.0, 0.26).shape(TdBurst.Style.DUST).wear(COLD)
	fx.stain(_hero.ground + _hero.aim * 40.0, TdStain.Kind.STREAK, 44.0, 0.5, Color.BLACK, COLD[1]) \
		.look.set_shader_parameter("aim", _hero.aim.angle())


func _on_landed() -> void:
	_hero.squash(Vector2(0.10, -0.09))
	fx.dust(_hero.ground, 6)


## 剛好閃過一下：時間像停了一拍，一圈薄荷色往外推。
func _on_slipped() -> void:
	if _has_slipped:
		return
	_has_slipped = true
	Sounds.play(&"slip")
	fx.burst(_hero.ground, 86.0, 0.5).shape(TdBurst.Style.SOUND).wear(MINT)
	fx.flare(_hero.ground, _hero.aim.orthogonal(), 38.0, MINT[1], true)
	fx.spray(_hero.ground, TdSpray.Kind.STAR, 10, MINT, {speed = Vector2(40.0, 170.0)})
	fx.ghost(_hero, _shade_of(_hero), Color(MINT[1], 1.8))
	fx.lights.flash(_hero.ground, MINT[1], 150.0, 1.6, 0.25)


## 受傷：提燈晃得火星亂噴。用冷色，紅色只留給預告。
func _on_hurt(hit: HitInfo) -> void:
	Sounds.play(&"hurt")
	var is_big := hit.amount >= _hero.max_health * 0.15
	_hero.squash(Vector2(0.18, -0.16))
	fx.flare(_hero.ground, Vector2(1, -0.6), 34.0 if is_big else 24.0, COLD[1], true)
	fx.spray(_hero.ground, TdSpray.Kind.SPARK, 20, paint(&"lantern"), {speed = Vector2(60.0, 240.0)})
	fx.spray(_hero.ground, TdSpray.Kind.GLASS, 8, COLD, {speed = Vector2(40.0, 160.0)})


## 傘或影子替主角擋下一次。
func _on_guarded(words: String) -> void:
	Sounds.play(&"guard")
	var colors := YELLOW if words.begins_with("傘") else CLAW
	fx.burst(_hero.ground, 66.0, 0.4).shape(TdBurst.Style.SOUND).wear(colors)
	fx.flare(_hero.ground + _hero.look * 14.0, _hero.look.orthogonal(), 40.0, colors[1], true)
	fx.spray(_hero.ground + _hero.look * 14.0, TdSpray.Kind.PETAL, 14, colors, {
		speed = Vector2(40.0, 180.0), rise = Vector2(30.0, 120.0),
	})
	fx.lights.flash(_hero.ground, colors[1], 140.0, 1.6, 0.25)


func _on_newcomer(node: Node) -> void:
	var foe := node as TdEnemy
	if foe is TdDouble:
		# 分身的材質是從本尊複製的，剛被打過的亮光不能跟著帶過去。
		foe.settle()
	elif foe != null and not foe is TdBoss:
		foe.swung.connect(_on_foe_swung.bind(foe))
	elif node is TdRideBus or node is TdBulb or node is TdTicket:
		_flying[node as Node2D] = Vector2.INF
	elif node is TdLoot:
		_on_dropped.call_deferred(node)


## 撿起來才算。換地圖時是先移出場景再刪，不會走到這裡。
func _on_leaving(node: Node) -> void:
	if node is Node2D:
		_flying.erase(node)
		_turned.erase(node)
	if not node.is_queued_for_deletion() or _hero.map == null:
		return
	var loot := node as TdLoot
	var marker := node as TdMarker
	if loot != null and loot.ground.distance_to(_hero.ground) < 30.0:
		Sounds.play(GOT[clampi(loot.item.rarity(), 0, 3)])
		_gain.call_deferred(loot.ground, loot.item.tint(), loot.item.rarity())
	elif marker != null and not marker.is_exit and marker.ground.distance_to(_hero.ground) < 30.0:
		Sounds.play(&"shard")
		_gain.call_deferred(marker.ground, Color(0.55, 0.78, 1.0), 0)


## 好東西掉下來的那一刻，遠遠就要看得到。
func _on_dropped(loot: TdLoot) -> void:
	# 等一拍才生，這時可能已經離場。
	if not is_instance_valid(loot) or not fx.is_inside_tree() or loot.item.rarity() < 2:
		return
	var tint := loot.item.tint()
	Sounds.play(&"drop_good")
	fx.burst(loot.ground, 60.0, 0.5).shape(TdBurst.Style.SOUND) \
		.paint(tint.darkened(0.6), tint, Color.WHITE)
	fx.spray(loot.ground, TdSpray.Kind.STAR, 12, [Color.WHITE, tint, tint.darkened(0.3)], {
		speed = Vector2(20.0, 80.0), rise = Vector2(40.0, 120.0), stagger = 0.3,
	})


## 拿到東西：光從地上繞著身體往上走。越稀有越亮，傳奇像升級。
func _gain(at: Vector2, tint: Color, rarity: int) -> void:
	if not fx.is_inside_tree():
		return
	var colors: Array[Color] = [tint.lightened(0.6), tint, tint.darkened(0.45)]
	var power := 1.0 + 0.45 * rarity
	fx.burst(at, 34.0 * power, 0.45).shape(TdBurst.Style.SOUND).wear(colors)
	for ring: int in 2 + rarity:
		for index: int in 9:
			var turn := TAU * index / 9.0 + ring * 0.5
			var spark := fx.add_spark(
				_hero.ground + Vector2.from_angle(turn) * 15.0, colors[index % 2], 0.45 + 0.1 * ring
			)
			spark.speed = Vector2.from_angle(turn + PI * 0.55) * 60.0
			spark.rise = 60.0 + 34.0 * ring
			spark.fall = 0.0
			spark.size = 2.0
	fx.spray(_hero.ground, TdSpray.Kind.STAR, 5 + 5 * rarity, colors, {
		speed = Vector2(4.0, 40.0), lift = Vector2(4.0, 30.0), rise = Vector2(30.0, 90.0),
		stagger = 0.25,
	})
	if rarity >= 2:
		fx.book(_hero.ground, TdFlipbook.Kind.GATHER, 78.0 * power, 0.95, tint, 26.0)
	_hero.shine(tint)
	fx.lights.flash(at, tint, 90.0 * power, 0.9 * power, 0.35)
	if rarity < 3:
		return
	fx.ghost(_hero, _shade_of(_hero), Color(tint, 2.0))
	var column := fx.pillar(_hero.ground - Vector2(6, 6), 20.0, 130.0, 0.8)
	if column != null:
		column.paint(tint.darkened(0.7), tint.darkened(0.3), tint, colors[0])
	fx.later(0.22, func() -> void:
		fx.burst(at, 110.0, 0.7).wear(colors))
	Feel.shake(3.0)


# --- 怪 -------------------------------------------------------------------


## 怪出手的那一刻。揮爪子的留爪痕，衝撞的留殘影，丟東西的甩一下。
func _on_foe_swung(foe: TdEnemy) -> void:
	var colors := paint(&"whisper") if foe.is_charmed() else CLAW
	if foe.charge_speed > 0.0:
		_chargers.append(foe)
		Sounds.play(&"charge")
		fx.burst(foe.ground, 44.0, 0.3).shape(TdBurst.Style.DUST).wear(colors)
		return
	if foe is TdThrower or foe is TdKeeper:
		Sounds.play(&"toss")
		fx.flare(foe.ground, foe.aim, 18.0, colors[1], false, foe.tall * 0.8)
		return
	Sounds.play(&"claw")
	var arc := fx.sweep(
		foe, foe.strike_reach, foe.strike_half_angle, 1.0 if randf() < 0.5 else -1.0, foe.is_guard
	)
	arc.arc.set_shader_parameter("claws", 4.0 if foe.is_guard else 3.0)
	for index: int in 3:
		var color := colors[index]
		var title: StringName = [&"hot", &"mid", &"deep"][index]
		arc.arc.set_shader_parameter(title, Vector3(color.r, color.g, color.b))
	fx.place(arc)
	if foe.is_guard:
		fx.dust(foe.ground + foe.aim * foe.strike_reach * 0.6, 14)
		Feel.shake(2.0)


func _shade_of(actor: TdActor) -> ShaderMaterial:
	return fx.lights.figure_material(actor.sheet, false)
