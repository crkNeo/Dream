class_name TdPawnEffects
extends RefCounted
## 從每個人的東西長出來的特效：當票是紙和火、鈴是一圈圈的銅聲、印章是墨、鬧鐘是發條、公車是車燈。
## 都避開紅色，不和攻擊預告混在一起。

const ROAD := Color(0.05, 0.05, 0.09)

var fx: TdEffects


func _init(effects: TdEffects) -> void:
	fx = effects


## 當票黏上去：啪一下，掉幾片紙屑。
func stick(at: Vector2) -> void:
	Sounds.play(&"ticket_stick")
	var colors := fx.cast.paint(&"ticket")
	fx.spray(at, TdSpray.Kind.PAPER, 5, colors, {speed = Vector2(20.0, 80.0)})
	fx.flare(at, Vector2(1, 0.4), 13.0, colors[1])


## 沒黏到：整張飄下來。
func flutter(at: Vector2) -> void:
	fx.spray(at, TdSpray.Kind.PAPER, 6, fx.cast.paint(&"ticket"), {speed = Vector2(5.0, 45.0)})


## 引爆：青色的火從裡面燒出來，紙灰往上飄，地上燒黑一塊。票越多越亮。
## 光圈不大，因為只傷被黏的那一隻。
func tear(at: Vector2, count: int) -> void:
	Sounds.play(&"ticket_burn")
	var colors := fx.cast.paint(&"ticket")
	var wide := 24.0 + 9.0 * count
	fx.burst(at, wide, 0.4).wear(colors)
	fx.stain(at, TdStain.Kind.BURN, wide * 0.8, 2.4, Color(0.04, 0.05, 0.07), colors[1])
	var column := fx.pillar(at, 9.0 + 3.0 * count, 40.0 + 16.0 * count, 0.42)
	if column != null:
		column.paint(Color(0.02, 0.2, 0.22), colors[2], colors[1], colors[0])
	fx.spray(at, TdSpray.Kind.PAPER, 9 * count, colors, {
		speed = Vector2(30.0, 190.0), rise = Vector2(50.0, 170.0), lift = Vector2(8.0, 30.0),
	})
	fx.spray(at, TdSpray.Kind.SPARK, 14 * count, colors, {speed = Vector2(60.0, 280.0)})
	# 燒剩的紙灰，一邊亮一邊往上。
	fx.spray(at, TdSpray.Kind.PETAL, 6 * count, [colors[1], colors[2], Color(0.1, 0.1, 0.14)], {
		speed = Vector2(4.0, 50.0), rise = Vector2(20.0, 60.0), fall = -20.0, stagger = 0.25,
		size = Vector2(2.0, 4.0), life = Vector2(0.6, 1.4), glow = 0.5,
	})
	fx.flare(at, Vector2(1, -1), 28.0 + 9.0 * count, colors[1], true)
	fx.lights.flash(at, colors[1], 90.0 + 34.0 * count, 1.2 + 0.4 * count, 0.22)


## 銅聲：一圈圈細線往外推，第二響亮一點、多一圈。
func ring(at: Vector2, reach: float, is_echo: bool) -> void:
	var colors := fx.cast.paint(&"bell")
	fx.burst(at, reach * 1.3, 0.62).shape(TdBurst.Style.SOUND).wear(colors)
	if is_echo:
		fx.burst(at, reach * 0.9, 0.42).shape(TdBurst.Style.SPIKE).wear(colors)
	for index: int in 28:
		var way := Vector2.from_angle(TAU * index / 28.0)
		var spark := fx.add_spark(at + way * 14.0, colors[index % 2], randf_range(0.25, 0.5))
		spark.speed = way * randf_range(190.0, 330.0)
		spark.lift = randf_range(3.0, 12.0)
		spark.rise = randf_range(10.0, 50.0)
	fx.spray(at, TdSpray.Kind.STAR, 14 if is_echo else 9, colors, {
		speed = Vector2(60.0, 210.0), lift = Vector2(6.0, 30.0),
	})
	fx.dust(at, 9)
	fx.flare(at, Vector2(1, -1), 44.0 if is_echo else 34.0, colors[1], true, 14.0)
	fx.stain(at, TdStain.Kind.WARM, reach * 0.7, 0.8, Color.BLACK, colors[1])
	fx.lights.flash(at, Color(1.0, 0.8, 0.42), 200.0, 2.2 if is_echo else 1.7, 0.28)
	Sounds.play(&"bell_ring", 0.84 if is_echo else 1.0)


## 章落地：先是墨往外一坨一坨甩，再是塵，地上留下還沒乾的印子，契紙慢慢飄下來。
func press(at: Vector2, reach: float) -> void:
	Sounds.play(&"stamp_down")
	var colors := fx.cast.paint(&"stamp")
	fx.stain(at, TdStain.Kind.INK, reach * 1.5, 2.6, Color(0.05, 0.08, 0.34), colors[1])
	var seal := TdSeal.new()
	seal.reach = reach
	seal.position = fx.spot_of(at)
	fx.place(seal)
	fx.burst(at, reach * 1.9, 0.5).shape(TdBurst.Style.SPLASH).wear(colors)
	fx.burst(at, reach * 2.3, 0.6).shape(TdBurst.Style.DUST).paint(
		Color(0.1, 0.1, 0.22), Color(0.34, 0.38, 0.62), colors[0]
	)
	fx.spray(at, TdSpray.Kind.DROP, 40, colors, {
		spread = reach * 0.6, speed = Vector2(50.0, 260.0), rise = Vector2(70.0, 230.0),
		lift = Vector2(0.0, 8.0),
	})
	fx.spray(at, TdSpray.Kind.PAPER, 14, [colors[0], Color(0.96, 0.92, 0.8), colors[1]], {
		spread = reach * 0.7, speed = Vector2(30.0, 130.0), rise = Vector2(90.0, 190.0),
		lift = Vector2(0.0, 10.0),
	})
	fx.spray(at, TdSpray.Kind.CHUNK, 12, TdEffects.EARTH, {
		spread = reach * 0.8, speed = Vector2(40.0, 170.0), rise = Vector2(90.0, 210.0),
	})
	fx.lights.flash(at, Color(0.5, 0.66, 1.0), 230.0, 2.4, 0.25)
	Feel.push(Vector2.DOWN, 5.0)


## 鬧鐘震一次：地上亮出一面鐘，刻度跟著往外推，發條和齒輪跳起來。一圈比一圈大、比一圈低沉。
func quake(at: Vector2, reach: float, beat: int) -> void:
	var colors := fx.cast.paint(&"alarm")
	fx.burst(at, reach * 1.12, 0.46).shape(TdBurst.Style.SOUND, 12).wear(colors)
	fx.dust(at, 10 + 6 * beat)
	fx.spray(at, TdSpray.Kind.STAR, 6 + 4 * beat, colors, {
		spread = reach * 0.5, speed = Vector2(30.0, 150.0), rise = Vector2(20.0, 70.0),
	})
	fx.spray(at, TdSpray.Kind.CHUNK, 5 + 4 * beat, colors, {
		speed = Vector2(30.0, 150.0), rise = Vector2(110.0, 220.0), size = Vector2(2.0, 4.5),
	})
	# 鐘的兩側一左一右兩道震動線，一次比一次長。
	for side: float in [1.0, -1.0]:
		var ear := at + Vector2(1, -1) * side * 11.0
		fx.flare(ear, Vector2(1, -1), 14.0 + 7.0 * beat, colors[1], false, 26.0)
	fx.lights.flash(at, Color(0.84, 0.94, 1.0), reach * 1.8, 0.9 + 0.2 * beat, 0.18)
	Feel.push(Vector2.DOWN, 1.5 + 1.5 * beat)
	Sounds.play(&"alarm_ring", 1.15 - 0.1 * beat)


## 公車開出去：車頭燈照出一道扇形，排氣管往後噴煙，掉出幾張車票。
func depart(at: Vector2, way: Vector2) -> void:
	Sounds.play(&"bus_go")
	var colors := fx.cast.paint(&"bus")
	fx.burst(at + way * 10.0, 130.0, 0.4, way.angle(), 0.42).shape(TdBurst.Style.SOUND) \
		.paint(colors[2], colors[0], Color.WHITE)
	fx.spray(at, TdSpray.Kind.SMOKE, 9, TdEffects.EARTH, {
		aim = way.angle() + PI, cone = 0.5, speed = Vector2(30.0, 130.0), rise = Vector2(6.0, 24.0),
	})
	fx.spray(at, TdSpray.Kind.PAPER, 7, colors, {
		aim = way.angle() + PI, cone = 1.0, speed = Vector2(20.0, 110.0), rise = Vector2(60.0, 130.0),
	})
	fx.lights.flash(at + way * 50.0, colors[0], 150.0, 1.4, 0.3)


## 公車到底，急煞調頭：兩道煞車痕，火星順著甩出去。
func turn_bus(at: Vector2, way: Vector2) -> void:
	Sounds.play(&"bus_turn")
	var colors := fx.cast.paint(&"bus")
	for side: float in [6.0, -6.0]:
		var line := fx.stain(
			at + way.orthogonal() * side, TdStain.Kind.STREAK, 30.0, 1.8, ROAD, colors[0]
		)
		line.look.set_shader_parameter("aim", way.angle())
	fx.spray(at, TdSpray.Kind.SPARK, 24, colors, {
		aim = way.angle(), cone = 0.9, speed = Vector2(80.0, 280.0), lift = Vector2(0.0, 6.0),
	})
	fx.burst(at, 48.0, 0.32).shape(TdBurst.Style.DUST).wear(colors)
	fx.dust(at, 12)


## 倒下爆開：影子像玻璃一樣從裡面裂開，淡綠的碎片往外噴。
func blast(at: Vector2, reach: float) -> void:
	Sounds.play(&"blast")
	var colors := fx.cast.paint(&"blast")
	fx.burst(at, reach * 1.2, 0.4).shape(TdBurst.Style.SHARD).wear(colors)
	fx.spray(at, TdSpray.Kind.GLASS, 24, colors, {
		speed = Vector2(60.0, 270.0), rise = Vector2(50.0, 190.0), lift = Vector2(4.0, 34.0),
	})
	fx.spray(at, TdSpray.Kind.SPARK, 16, colors, {speed = Vector2(80.0, 320.0)})
	fx.stain(at, TdStain.Kind.BURN, reach * 0.55, 1.6, Color(0.03, 0.07, 0.06), colors[1])
	fx.flare(at, Vector2(1, -1), 40.0, colors[1], true)
	fx.lights.flash(at, Color(0.55, 1.0, 0.7), 150.0, 1.6, 0.2)
