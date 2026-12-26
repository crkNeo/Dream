class_name TdFearEffects
extends RefCounted
## 恐懼的特效：手電筒的光、黑影、手、刀痕。

## 碎玻璃：暖的是燈光，冷的是反光。
const GLASS: Array[Color] = [Color(1.0, 0.92, 0.62), Color(0.78, 0.88, 1.0)]

var fx: TdEffects


func _init(effects: TdEffects) -> void:
	fx = effects


## 燈泡散射：手電筒在面前閃了兩下，燈泡從光裡飛出去。
func beam(at: Vector2, aim: Vector2) -> void:
	var light := TdBeam.new()
	light.aim = aim
	light.position = fx.spot_of(at)
	fx.place(light)


## 燈泡飛出去的那一刻：鎢絲燒斷的光往前一掃，玻璃渣跟著噴，地上留一片餘溫。
func spit(at: Vector2, aim: Vector2) -> void:
	Sounds.play(&"bulb_go")
	var colors := fx.cast.paint(&"teeth")
	fx.burst(at, 150.0, 0.46, aim.angle(), 0.62).shape(TdBurst.Style.SHARD).wear(colors)
	var ahead := {
		aim = aim.angle(), cone = 0.5, lift = Vector2(8.0, 30.0), rise = Vector2(20.0, 130.0),
	}
	fx.spray(at + aim * 24.0, TdSpray.Kind.GLASS, 26, [GLASS[0], GLASS[1], colors[2]], ahead.merged({
		speed = Vector2(60.0, 420.0),
	}))
	fx.spray(at + aim * 16.0, TdSpray.Kind.SPARK, 18, [colors[1], colors[1], colors[2]], ahead.merged({
		speed = Vector2(120.0, 520.0),
	}))
	fx.stain(at + aim * 62.0, TdStain.Kind.WARM, 60.0, 0.9, Color.BLACK, colors[1])
	fx.lights.flash(at + aim * 34.0, Color(1.0, 0.8, 0.6), 190.0, 2.0, 0.2)


## 黑影落地：黑柱沖天、衝擊波、一圈手伸出來。
func open_shadow(at: Vector2, reach: float, seconds: float) -> void:
	Sounds.play(&"shadow_open")
	fx.burst(at, reach * 1.7, 0.55)
	fx.pillar(at, reach * 0.55, 118.0, 0.45)
	fx.ink(at, reach * 0.8, 26)
	fx.spray(at, TdSpray.Kind.SMOKE, 14, TdEffects.MURK, {
		spread = reach * 0.8, speed = Vector2(20.0, 120.0), rise = Vector2(10.0, 60.0),
		size = Vector2(16.0, 32.0),
	})
	fx.spray(at, TdSpray.Kind.DROP, 20, fx.cast.paint(&"shadow"), {
		spread = reach * 0.4, speed = Vector2(40.0, 190.0), rise = Vector2(90.0, 230.0),
	})
	fx.lights.flash(at, Color(0.62, 0.32, 1.0), 260.0, 3.2, 0.4)
	for index: int in 9:
		var angle := TAU * index / 9.0 + randf_range(-0.2, 0.2)
		var spot := at + Vector2.from_angle(angle) * reach * randf_range(0.66, 0.92)
		if fx.map != null and not fx.map.has_sight(at, spot):
			continue
		# 靠近畫面下方的手矮一點，才不會擋住裡面的敵人。
		var is_front := TdMap.to_screen(spot - at).y > 0.0
		var wait := randf_range(0.05, 0.35)
		fx.hand(spot, wait, seconds - wait - randf_range(0.0, 0.3), 0.55 if is_front else 0.95)


## 每疊一層恐慌，就有一隻手從背後抓住敵人。
func grab(at: Vector2) -> void:
	Sounds.play(&"shadow_grab")
	fx.hand(at + Vector2(-5, -5), 0.0, 0.55, 1.0)
	fx.ink(at, 9.0, 8)


## 恐慌傳出去的那一刻，倒下的敵人炸開。
func erupt(at: Vector2) -> void:
	fx.burst(at, 96.0, 0.45)
	fx.pillar(at, 20.0, 84.0, 0.5)
	fx.stain(at, TdStain.Kind.INK, 46.0, 1.8, Color(0.06, 0.02, 0.13), Color(0.55, 0.3, 0.95))
	fx.spray(at, TdSpray.Kind.DROP, 22, fx.cast.paint(&"shadow"), {
		speed = Vector2(40.0, 230.0), rise = Vector2(60.0, 200.0),
	})
	fx.lights.flash(at, Color(0.66, 0.36, 1.0), 200.0, 2.6, 0.3)


## 貼背追擊收刀：砍過的地方同時炸開一個叉。
func finish_chase(spots: Array[Vector2]) -> void:
	Sounds.play(&"chase_end")
	for spot: Vector2 in spots:
		# 四個地方同時炸，單個要小一點，才不會洗掉紅色預告。
		var wave := fx.burst(spot, 58.0, 0.4)
		wave.dim(0.8)
		fx.pillar(spot, 13.0, 66.0, 0.4)
		for turn: float in [0.8, -0.8]:
			var cut := TdCut.new()
			cut.position = fx.spot_of(spot) + Vector2(0, 1)
			cut.tilt = turn
			cut.length = 54.0
			cut.thick = 9.0
			fx.place(cut)
		fx.ink(spot, 8.0, 8)
		fx.spray(spot, TdSpray.Kind.PETAL, 9, fx.cast.paint(&"chase"), {
			speed = Vector2(30.0, 150.0), rise = Vector2(30.0, 110.0),
		})
		fx.stain(spot, TdStain.Kind.BURN, 26.0, 1.4, Color(0.05, 0.02, 0.1), Color(0.72, 0.42, 1.0))
		fx.lights.flash(spot, Color(0.7, 0.42, 1.0), 150.0, 2.4, 0.22)


## 燈泡破在敵人或牆上：玻璃往回彈，鎢絲最後亮一下。
func chip(at: Vector2, heading: Vector2) -> void:
	Sounds.play(&"bulb_hit")
	var colors := fx.cast.paint(&"teeth")
	fx.burst(at, 30.0, 0.26).shape(TdBurst.Style.SHARD).wear(colors)
	fx.spray(at, TdSpray.Kind.GLASS, 7, [GLASS[0], GLASS[1], colors[2]], {
		aim = heading.angle() + PI, cone = 1.1, speed = Vector2(20.0, 170.0),
		lift = Vector2(12.0, 20.0), rise = Vector2(20.0, 80.0),
	})
	fx.book(at, TdFlipbook.Kind.GLASS, 62.0, 0.4, colors[1], 16.0)
	fx.flare(at, heading.orthogonal(), 15.0, colors[1], false, 16.0)


## 恐慌竄到另一個敵人身上。
func thread(from: Vector2, to: Vector2) -> void:
	var line := TdThread.new()
	line.from = from
	line.to = to
	line.position = TdMap.to_screen(from.lerp(to, 0.5))
	line.z_index = 1
	fx.place(line)
	fx.ink(to, 6.0, 12)
	fx.hand(to + Vector2(-5, -5), 0.18, 0.5, 1.0)


## 貼背追擊：從原地拉到敵人背後的一道影子，加上一刀。
func hop(from: Vector2, to: Vector2, target: Vector2) -> void:
	Sounds.play(&"chase_hop")
	var cut := TdCut.new()
	cut.position = TdMap.to_screen(target) + Vector2(0, 1)
	cut.heading = TdMap.to_screen(target - to)
	cut.from = TdMap.to_screen(from - target)
	cut.to = TdMap.to_screen(to - target)
	fx.place(cut)
	fx.ink(from, 9.0, 8)
	fx.spray(from, TdSpray.Kind.SMOKE, 7, fx.cast.paint(&"shadow"), {
		speed = Vector2(10.0, 60.0), lift = Vector2(2.0, 34.0), rise = Vector2(6.0, 30.0),
	})
	# 踏過的地方一道擦痕，連起來就是這一趟的路線。
	if from.distance_to(to) > 20.0:
		fx.stain(from.lerp(to, 0.5), TdStain.Kind.STREAK, from.distance_to(to) * 0.5, 0.7,
			Color(0.05, 0.02, 0.1), Color(0.72, 0.42, 1.0)
		).look.set_shader_parameter("aim", (to - from).angle())
	fx.burst(target, 46.0, 0.25)
	# 連續四刀，每刀只微微亮，重的留給收刀。
	fx.lights.flash(target, Color(0.66, 0.4, 1.0), 120.0, 0.9, 0.18)
