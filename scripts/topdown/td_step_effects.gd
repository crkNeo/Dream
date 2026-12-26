class_name TdStepEffects
extends RefCounted
## 王的特效：腳步、招式落地、衝刺、破綻、打倒。每隻王掉出來的是客人自己的東西。
## 牠躲在門裡或混在分身裡的時候，這裡不能在牠身上放任何東西，不然一看就知道在哪。

const DARK := Color(0.05, 0.04, 0.09)
## 每隻王的顏色（亮、中、暗）和掉出來的東西。大衣和沒寫到的王用 PLAIN：布的灰紫。
const BOXES: Array[Color] = [
	Color(1.0, 0.94, 0.8), Color(0.84, 0.66, 0.42), Color(0.4, 0.27, 0.22)
]
const YELLOW: Array[Color] = [
	Color(1.0, 0.97, 0.72), Color(0.98, 0.82, 0.3), Color(0.3, 0.34, 0.54)
]
const NAMES: Array[Color] = [
	Color(0.96, 0.97, 1.0), Color(0.6, 0.72, 0.96), Color(0.14, 0.2, 0.52)
]
const DAWN: Array[Color] = [
	Color(0.92, 0.98, 1.0), Color(0.45, 0.76, 1.0), Color(0.12, 0.24, 0.56)
]
const PLAIN: Array[Color] = [
	Color(0.95, 0.92, 1.0), Color(0.66, 0.58, 0.94), Color(0.24, 0.16, 0.46)
]
const GOLD: Array[Color] = [
	Color(1.0, 0.95, 0.75), Color(1.0, 0.68, 0.24), Color(0.58, 0.38, 0.14)
]
## 招式生效的聲音。沒寫的照預告的形狀。
const SHAPES: Dictionary[TdHazard.Shape, StringName] = {
	TdHazard.Shape.CIRCLE: &"king_slam", TdHazard.Shape.SECTOR: &"king_sweep",
	TdHazard.Shape.LANE: &"king_rush", TdHazard.Shape.FIELD: &"king_field",
}
const VOICES: Dictionary[TdBoss.Move, StringName] = {
	TdBoss.Move.THROW: &"king_box", TdBoss.Move.DOORS: &"king_door",
	TdBoss.Move.SPLIT: &"king_door", TdBoss.Move.NOTES: &"king_paper",
	TdBoss.Move.UMBRELLA: &"guard", TdBoss.Move.WHIP: &"king_whip",
	TdBoss.Move.READ: &"king_paper", TdBoss.Move.BUS: &"bus_go",
	TdBoss.Move.BELL: &"king_bell", TdBoss.Move.SNIP: &"king_scissors",
	TdBoss.Move.RIBBON: &"king_whip", TdBoss.Move.PETALS: &"king_leaves",
	TdBoss.Move.DRAW: &"king_balls", TdBoss.Move.TOPPLE: &"king_topple",
	TdBoss.Move.SAME: &"king_balls", TdBoss.Move.BEAM: &"king_beam",
	TdBoss.Move.BRAKE: &"king_brake", TdBoss.Move.RINGS: &"king_ring",
	TdBoss.Move.CORD: &"king_whip", TdBoss.Move.EIGHTH: &"king_ring",
}

var fx: TdEffects

var _boss: TdBoss
var _ghost: ShaderMaterial
var _colors: Array[Color] = PLAIN
## 掉兩種東西：第一種輕，第二種重。
var _matter: Array[TdSpray.Kind] = [TdSpray.Kind.PETAL, TdSpray.Kind.CHUNK]
var _style := TdBurst.Style.DUST
var _beat := 0
var _was_weak := false
var _ring: TdCharge


func _init(effects: TdEffects) -> void:
	fx = effects


func watch(boss: TdBoss, ghost_material: ShaderMaterial) -> void:
	_boss = boss
	_was_weak = false
	_ghost = ghost_material
	_ghost.set_shader_parameter("vanish", 1.0)
	_dress(boss)
	boss.stepped.connect(_on_step)
	boss.hazard_burst.connect(_on_hazard)
	boss.hazard_placed.connect(_on_placed)
	boss.move_changed.connect(_on_move)
	boss.enraged.connect(_on_enraged)
	boss.stopped.connect(_on_stopped)
	boss.defeated.connect(func() -> void: _on_defeated(boss))


func _dress(boss: TdBoss) -> void:
	_colors = PLAIN
	_matter = [TdSpray.Kind.PETAL, TdSpray.Kind.CHUNK]
	_style = TdBurst.Style.DUST
	if boss is TdBossReturns:
		_colors = BOXES
		_matter = [TdSpray.Kind.PAPER, TdSpray.Kind.CHUNK]
	elif boss is TdBossStranger:
		_colors = YELLOW
		_matter = [TdSpray.Kind.PAPER, TdSpray.Kind.DROP]
		_style = TdBurst.Style.SPLASH
	elif boss is TdBossRoster:
		_colors = NAMES
		_matter = [TdSpray.Kind.PAPER, TdSpray.Kind.DROP]
		_style = TdBurst.Style.SPLASH
	elif boss is TdBossYesterday:
		_colors = DAWN
		_matter = [TdSpray.Kind.STAR, TdSpray.Kind.GLASS]
		_style = TdBurst.Style.SOUND


## 看得到牠，而且場上沒有牠的分身。
func _is_in_the_open() -> bool:
	return is_instance_valid(_boss) and _boss.visible and _boss.move != TdBoss.Move.SPLIT


## 衝刺時的光絲和破綻的金圈，每次更新看一下。
func tick() -> void:
	if not is_instance_valid(_boss):
		return
	_beat += 1
	var is_weak := _boss.is_weak()
	if is_weak != _was_weak:
		_was_weak = is_weak
		if is_weak:
			_open_weak()
		elif is_instance_valid(_ring):
			_ring.queue_free()
	if is_weak and _beat % 5 == 0:
		var way := Vector2.from_angle(randf() * TAU)
		var spark := fx.add_spark(_boss.ground + way * _boss.radius * 2.0, GOLD[randi() % 2], 0.8)
		spark.rise = randf_range(24.0, 60.0)
		spark.fall = -10.0
		spark.size = 2.0
	if not _boss.is_rushing() or not _is_in_the_open():
		return
	for index: int in 3:
		var side := _boss.aim.orthogonal() * randf_range(-20.0, 20.0)
		var spark := fx.add_spark(_boss.ground + side, _colors[index % 2], randf_range(0.2, 0.4))
		spark.speed = -_boss.aim * randf_range(140.0, 320.0)
		spark.lift = randf_range(4.0, 80.0)
		spark.fall = 0.0
	if _beat % 4 == 0:
		fx.ghost(_boss, _ghost_copy(), Color(_colors[1], 1.1))


## 倒下露出破綻：金色的圈，剩多久看外圈。
func _open_weak() -> void:
	Sounds.play(&"king_weak")
	var at := _boss.ground
	fx.burst(at, 96.0, 0.6).shape(TdBurst.Style.SOUND).wear(GOLD)
	fx.flare(at, Vector2(1, -1), 54.0, GOLD[1], true, 30.0)
	_ring = fx.cast.weak_ring(at, _boss.radius * 2.4, _boss.data.weak_time)


## 每走一步：一個鞋印，一圈聲波。
func _on_step(at: Vector2, heading: Vector2, is_left: bool) -> void:
	Sounds.play(&"king_step")
	_print_shoe(at, heading, is_left)
	var is_running := _boss.is_rushing()
	var wave := _wave(at, 62.0 if is_running else 40.0, 0.5)
	wave.dim(0.8 if is_running else 0.45)
	if is_running:
		fx.dust(at, 12)
		_scatter(at, 6, 0.6)
		Feel.shake(2.5)


func _on_placed(hazard: TdHazard, during: TdBoss.Move) -> void:
	Sounds.play(&"warn")
	if during != TdBoss.Move.CROWD:
		return
	var foot := TdPhantom.new()
	foot.sheet = _boss.sheet
	foot.heading = hazard.aim
	foot.windup = hazard.windup
	foot.material = _ghost_copy()
	foot.position = fx.spot_of(hazard.ground)
	fx.place(foot)


func _on_hazard(hazard: TdHazard, during: TdBoss.Move) -> void:
	Sounds.play(VOICES.get(during, SHAPES.get(hazard.shape, &"king_sweep")))
	match hazard.shape:
		TdHazard.Shape.CIRCLE:
			_slam(hazard, during)
		TdHazard.Shape.SECTOR:
			_sweep(hazard)
		TdHazard.Shape.SIGHT:
			_stare(hazard)
		_:
			Feel.shake(3.0)
			if during == TdBoss.Move.DOORS or during == TdBoss.Move.SPLIT:
				_rush_past(hazard)
			elif during == TdBoss.Move.WHIP:
				_lash(hazard)
			elif during == TdBoss.Move.BUS:
				_drive(hazard)
			elif during == TdBoss.Move.UMBRELLA:
				_scrape(hazard, 1.0)
				_wave(hazard.ground, 60.0, 0.4)
				for index: int in 5:
					var at := hazard.ground + hazard.aim * hazard.reach * (index + 0.5) / 5.0
					_scatter(at, 4, 0.7)


## 橫掃：沿著範圍的邊刮過去，掃起一片東西。
func _sweep(hazard: TdHazard) -> void:
	var way := hazard.aim.angle()
	fx.burst(hazard.ground, hazard.reach * 1.1, 0.46, way, hazard.half_angle) \
		.shape(_style).wear(_colors)
	for turn: float in [0.6, 0.0, -0.6]:
		_cut(hazard, turn)
	for index: int in 2:
		fx.spray(hazard.ground + hazard.aim * hazard.reach * 0.55, _matter[index], 14, _colors, {
			aim = way, cone = hazard.half_angle, spread = hazard.reach * 0.4,
			speed = Vector2(40.0, 240.0), rise = Vector2(40.0, 170.0),
		})
	fx.dust(hazard.ground + hazard.aim * hazard.reach * 0.7, 16)
	Feel.shake(5.0)
	Feel.push(TdMap.to_screen(hazard.aim), 4.0)


## 大範圍盯著看：地上一圈視線往外推，紙被吹起來。
func _stare(hazard: TdHazard) -> void:
	var at := hazard.ground
	fx.burst(at, hazard.reach, 0.8).shape(TdBurst.Style.SOUND).wear(_colors)
	fx.spray(at, _matter[0], 40, _colors, {
		spread = 40.0, speed = Vector2(120.0, 520.0), rise = Vector2(40.0, 200.0),
	})
	fx.lights.flash(at, _colors[0], hazard.reach, 2.0, 0.35)
	Feel.shake(6.0)


## 所有的門一起衝出人來：沿著預告留下一排殘影。
func _rush_past(hazard: TdHazard) -> void:
	var facing := FigureSheet.direction_of(hazard.aim)
	for index: int in 5:
		var at := hazard.ground + hazard.aim * hazard.reach * (index + 0.5) / 5.0
		var shade := TdGhost.new()
		shade.tint = Color(_colors[1], 1.3)
		shade.texture = _boss.sheet.color
		shade.centered = false
		shade.region_enabled = true
		# 不會跑的王，圖裡沒有跑步，用走路的。
		var act := "run" if _boss.sheet.actions.has("run") else "walk"
		shade.region_rect = _boss.sheet.region(act, index, facing)
		shade.offset = -_boss.sheet.origin
		shade.position = fx.spot_of(at)
		shade.material = _ghost_copy()
		fx.place(shade)
		fx.dust(at, 6)
	_scrape(hazard, 0.9)
	fx.spray(hazard.ground, _matter[0], 9, _colors, {
		aim = hazard.aim.angle(), cone = 0.4, speed = Vector2(120.0, 420.0),
	})


## 地上被擦過的兩道痕。
func _scrape(hazard: TdHazard, seconds: float) -> void:
	for side: float in [11.0, -11.0]:
		var middle := hazard.ground + hazard.aim * hazard.reach * 0.5
		var line := fx.stain(
			middle + hazard.aim.orthogonal() * side, TdStain.Kind.STREAK, hazard.reach * 0.5,
			seconds, DARK, _colors[1]
		)
		line.look.set_shader_parameter("aim", hazard.aim.angle())


## 名單甩出去：一條白紙沿著預告抽過去，尾端炸開一把紙和墨。
func _lash(hazard: TdHazard) -> void:
	var strip := TdStrip.new()
	strip.position = fx.spot_of(hazard.ground)
	strip.to = TdMap.to_screen(hazard.aim * hazard.reach)
	fx.place(strip)
	var tip := hazard.ground + hazard.aim * hazard.reach
	_scrape(hazard, 0.8)
	_wave(tip, 52.0, 0.4)
	for index: int in 2:
		fx.spray(tip, _matter[index], 12, _colors, {
			aim = hazard.aim.angle(), cone = 1.0, speed = Vector2(40.0, 230.0),
		})
	for index: int in 5:
		fx.spray(hazard.ground + hazard.aim * hazard.reach * index / 5.0, _matter[0], 3, _colors, {
			speed = Vector2(20.0, 90.0),
		})
	fx.dust(tip, 12)


## 昨天的公車開過去：輪胎痕、兩排燈、紙被風捲起來。
func _drive(hazard: TdHazard) -> void:
	_scrape(hazard, 1.4)
	fx.burst(hazard.ground, 150.0, 0.4, hazard.aim.angle(), 0.4) \
		.shape(TdBurst.Style.SOUND).wear(_colors)
	for index: int in 4:
		var at := hazard.ground + hazard.aim * hazard.reach * (index + 0.5) / 4.0
		fx.dust(at, 9)
		fx.spray(at, TdSpray.Kind.PAPER, 4, _colors, {
			aim = hazard.aim.angle(), cone = 0.7, speed = Vector2(60.0, 220.0),
		})


## 圓形落地：每一種東西砸下來都不一樣重。
func _slam(hazard: TdHazard, during: TdBoss.Move) -> void:
	var at := hazard.ground
	var reach := hazard.reach
	if during in [TdBoss.Move.THROW, TdBoss.Move.NOTES, TdBoss.Move.SPLIT]:
		# 箱子和便條只有灰塵和碎屑，不會把地面砸裂。
		_wave(at, reach * 1.5, 0.4)
		_scatter(at, 13, 0.8)
		fx.dust(at, 16)
		if during == TdBoss.Move.THROW:
			fx.stain(at, TdStain.Kind.BURN, reach * 0.8, 1.6, DARK, _colors[2])
		else:
			fx.stain(at, TdStain.Kind.INK, reach * 0.8, 1.6, _colors[2].darkened(0.5), _colors[1])
		Feel.shake(3.0)
		return
	if during == TdBoss.Move.BELL:
		fx.burst(at, reach * 1.25, 0.7).shape(TdBurst.Style.SOUND, 12).wear(_colors)
		_scatter(at, 14, 1.0)
		fx.stain(at, TdStain.Kind.WARM, reach * 0.8, 0.9, Color.BLACK, _colors[1])
		fx.lights.flash(at, _colors[1], 200.0, 1.4, 0.25)
		Feel.shake(4.0)
		return
	var is_heavy := during == TdBoss.Move.STOMP
	var crack := TdMark.new()
	crack.is_crack = true
	crack.glow = _colors[1]
	crack.reach = reach
	crack.life = 3.4 if is_heavy else 1.8
	crack.position = fx.spot_of(at)
	fx.place(crack)
	fx.stain(at, TdStain.Kind.BURN, reach * 0.95, crack.life * 0.8, DARK, _colors[1])
	_wave(at, reach * (2.3 if is_heavy else 1.6), 0.55)
	_scatter(at, 26 if is_heavy else 11, 1.3 if is_heavy else 0.9)
	fx.dust(at, 40 if is_heavy else 14)
	var power := 2.0 if is_heavy else 0.9
	fx.lights.flash(at, _colors[1], 200.0, power, 0.2)
	Feel.shake(7.0 if is_heavy else 3.5)
	if not is_heavy:
		return
	fx.burst(at, reach * 1.4, 0.4).shape(TdBurst.Style.SPIKE).wear(_colors)
	fx.spray(at, TdSpray.Kind.CHUNK, 26, TdEffects.EARTH, {
		spread = reach * 0.7, speed = Vector2(40.0, 210.0), rise = Vector2(130.0, 330.0),
		size = Vector2(3.0, 9.0), lift = Vector2(0.0, 4.0),
	})
	Feel.push(Vector2.DOWN, 7.0)
	# 餘震：慢半拍再滾出一圈塵。
	fx.later(0.16, func() -> void:
		fx.burst(at, reach * 2.7, 0.7).shape(TdBurst.Style.DUST).paint(DARK, _colors[2], _colors[1])
		fx.dust(at, 18))


func _on_move(next: TdBoss.Move) -> void:
	if next == TdBoss.Move.SPLIT:
		# 剛被打過的樣子不能帶進分身裡。
		_boss.settle()
	if next != TdBoss.Move.TRIP or not _boss.visible:
		return
	var at := _boss.ground + _boss.aim * 46.0
	fx.burst(at, 130.0, 0.7).shape(TdBurst.Style.DUST).wear(GOLD)
	_scatter(at, 16, 1.0)
	fx.dust(at, 34)
	Feel.shake(6.0)
	Feel.push(TdMap.to_screen(_boss.aim), 5.0)


## 半血：身上的東西抖落一圈。
func _on_enraged() -> void:
	Sounds.play(&"king_rage")
	if not _is_in_the_open():
		return
	var at := _boss.ground
	_wave(at, 170.0, 0.8)
	_scatter(at, 24, 1.3)
	var column := fx.pillar(at, 34.0, 130.0, 0.7)
	if column != null:
		column.paint(DARK, _colors[2], _colors[1], _colors[0])
	Feel.shake(6.0)


## 剩最後一口氣停下來：不炸，東西靜靜落下。
func _on_stopped() -> void:
	Sounds.play(&"king_stop")
	if not _boss.visible:
		return
	fx.burst(_boss.ground, 150.0, 1.4).shape(TdBurst.Style.SOUND).wear(GOLD).dim(0.6)
	fx.spray(_boss.ground, _matter[0], 26, _colors, {
		spread = 46.0, speed = Vector2(2.0, 30.0), lift = Vector2(50.0, 120.0),
		rise = Vector2(-10.0, 20.0), fall = 34.0, life = Vector2(2.0, 3.6), stagger = 0.8,
	})


## 打倒：先往裡吸一口氣，再一層一層散開，最後往上飄走。
func _on_defeated(boss: TdBoss) -> void:
	Sounds.play(&"king_down")
	var at := boss.ground
	fx.burst(at, 150.0, 0.34).pull_in().wear(_colors)
	fx.flare(at, Vector2(1, -1), 96.0, _colors[1], true, 50.0)
	fx.lights.flash(at, _colors[0], 380.0, 2.6, 0.7)
	fx.stain(at, TdStain.Kind.BURN, 88.0, 4.2, DARK, _colors[1])
	Feel.shake(10.0)
	Feel.push(Vector2.UP, 6.0)
	fx.book(at, TdFlipbook.Kind.GATHER, 250.0, 1.2, _colors[1], 50.0)
	fx.later(0.3, func() -> void:
		_wave(at, 250.0, 1.1)
		fx.burst(at, 150.0, 0.7).shape(TdBurst.Style.SPIKE).wear(_colors)
		var column := fx.pillar(at, 44.0, 170.0, 1.0)
		if column != null:
			column.paint(DARK, _colors[2], _colors[1], _colors[0])
		_scatter(at, 46, 1.9)
		fx.dust(at, 45)
		Feel.shake(8.0))
	fx.later(0.75, func() -> void:
		_wave(at, 330.0, 1.2).dim(0.6)
		_scatter(at, 20, 1.2))
	# 身體一路散掉，碎片往上走。
	for index: int in 4:
		fx.later(0.5 + 0.4 * index, func() -> void:
			fx.spray(at, _matter[0], 16, _colors, {
				spread = boss.radius * 1.4, speed = Vector2(2.0, 40.0), lift = Vector2(6.0, 110.0),
				rise = Vector2(14.0, 70.0), fall = -24.0, stagger = 0.4, life = Vector2(0.9, 2.0),
			})
			fx.spray(at, TdSpray.Kind.STAR, 9, [Color.WHITE, _colors[0], _colors[1]], {
				spread = boss.radius * 1.6, speed = Vector2(2.0, 30.0), lift = Vector2(6.0, 110.0),
				rise = Vector2(20.0, 80.0), stagger = 0.4, life = Vector2(0.7, 1.6),
			}))


## 把這隻王的東西撒出去。輕的多一點，重的跳得高一點。
func _scatter(at: Vector2, amount: int, power: float) -> void:
	fx.spray(at, _matter[0], amount, _colors, {
		speed = Vector2(20.0, 170.0) * power, rise = Vector2(50.0, 170.0) * power,
	})
	fx.spray(at, _matter[1], maxi(amount * 2 / 3, 3), _colors, {
		speed = Vector2(30.0, 190.0) * power, rise = Vector2(80.0, 210.0) * power,
	})


func _print_shoe(at: Vector2, heading: Vector2, is_left: bool) -> void:
	var mark := TdMark.new()
	mark.heading = heading
	mark.is_left = is_left
	mark.position = fx.spot_of(at)
	fx.place(mark)


func _wave(at: Vector2, reach: float, seconds: float) -> TdBurst:
	return fx.burst(at, reach, seconds).shape(_style).wear(_colors)


func _cut(hazard: TdHazard, turn: float) -> void:
	var cut := TdCut.new()
	cut.position = fx.spot_of(hazard.ground + hazard.aim.rotated(turn) * hazard.reach * 0.55)
	cut.heading = TdMap.to_screen(hazard.aim.rotated(turn))
	cut.tint = _colors[1]
	cut.length = 64.0
	cut.thick = 13.0
	fx.place(cut)


func _ghost_copy() -> ShaderMaterial:
	return _ghost.duplicate() as ShaderMaterial
