class_name TdLoveEffects
extends RefCounted
## 慾望的特效：嘴唇、絲帶、愛心、花瓣。

const PETAL: Array[Color] = [
	Color(1.0, 0.36, 0.6), Color(0.85, 0.12, 0.4), Color(1.0, 0.7, 0.84)
]

var fx: TdEffects


func _init(effects: TdEffects) -> void:
	fx = effects


## 愛心形的衝擊波。
func heart_burst(at: Vector2, reach: float, seconds: float) -> TdBurst:
	var wave := fx.burst(at, reach, seconds)
	wave.wave.set_shader_parameter("heart", 1.0)
	wave.paint(Color(0.75, 0.06, 0.4), Color(1.0, 0.32, 0.62), Color(1.0, 0.86, 0.93))
	return wave


## 花瓣，慢慢飄下來。
func petals(at: Vector2, spread: float, amount: int, power: float) -> void:
	for index: int in amount:
		var way := Vector2.from_angle(randf() * TAU)
		var spark := fx.add_spark(at + way * randf() * spread, PETAL.pick_random(), randf_range(0.6, 1.5))
		spark.speed = way * randf_range(0.1, 1.0) * power
		spark.lift = randf_range(10.0, 40.0)
		spark.rise = randf_range(10.0, 90.0)
		spark.fall = 70.0
		spark.size = randf_range(1.0, 2.6)


## 耳語迷魂出手：主角面前浮出一張大嘴唇。
func whisper_open(at: Vector2, aim: Vector2) -> void:
	var lips := TdLips.new()
	lips.is_big = true
	lips.life = 0.55
	# 浮在主角頭上，不擋前面的敵人。
	lips.lift = 84.0
	lips.position = fx.spot_of(at + aim * 12.0)
	fx.place(lips)
	heart_burst(at, 84.0, 0.45)
	petals(at + aim * 26.0, 14.0, 26, 130.0)
	fx.lights.flash(at + aim * 24.0, Color(1.0, 0.36, 0.6), 180.0, 2.0, 0.3)


## 傳到下一個人：絲帶、貼在耳邊的小嘴唇、腳下一圈愛心。
func whisper(from: Vector2, to: Vector2, order: int) -> void:
	var ribbon := TdRibbon.new()
	ribbon.position = fx.spot_of(from.lerp(to, 0.5))
	ribbon.from = fx.spot_of(from) - ribbon.position + Vector2(0, -34)
	ribbon.to = fx.spot_of(to) - ribbon.position + Vector2(0, -26)
	fx.place(ribbon)
	var lips := TdLips.new()
	lips.life = 0.5
	lips.lift = 34.0
	lips.position = fx.spot_of(to) + Vector2(20, 1)
	fx.place(lips)
	heart_burst(to, 42.0 + order * 9.0, 0.35)
	petals(to, 8.0, 10 + order * 4, 90.0)
	fx.lights.flash(to, Color(1.0, 0.36, 0.62), 110.0, 0.9, 0.2)


## 著迷滿了：粉紅光柱、大愛心波、頭上長出愛心。
func fall_in_love(enemy: TdEnemy) -> void:
	heart_burst(enemy.ground, 128.0, 0.6)
	var column := fx.pillar(enemy.ground, 24.0, 96.0, 0.6)
	if column != null:
		column.paint(
			Color(0.5, 0.03, 0.24), Color(0.85, 0.12, 0.42),
			Color(1.0, 0.42, 0.68), Color(1.0, 0.9, 0.95)
		)
	petals(enemy.ground, 12.0, 46, 170.0)
	fx.lights.flash(enemy.ground, Color(1.0, 0.36, 0.62), 210.0, 2.6, 0.35)
	var love := TdLove.new()
	love.host = enemy
	love.add_to_group(TdEffects.GROUP)
	enemy.add_child(love)


## 回神或倒下：愛心碎掉。
func break_love(at: Vector2, tall: float) -> void:
	fx.burst(at, 40.0, 0.25).paint(
		Color(0.6, 0.05, 0.3), Color(1.0, 0.4, 0.66), Color(1.0, 0.9, 0.95)
	)
	for index: int in 22:
		var way := Vector2.from_angle(randf() * TAU)
		var spark := fx.add_spark(at, PETAL.pick_random(), randf_range(0.3, 0.8))
		spark.speed = way * randf_range(20.0, 120.0)
		spark.lift = tall + 28.0
		spark.rise = randf_range(-20.0, 60.0)
		spark.size = randf_range(1.0, 3.9)


## 敵人打到敵人。粉紅色的刀痕，一眼看出不是主角打的。
func betray(at: Vector2, push: Vector2) -> void:
	var cut := TdCut.new()
	cut.position = fx.spot_of(at) + Vector2(0, 1)
	cut.heading = TdMap.to_screen(push)
	cut.tint = Color(1.0, 0.24, 0.56)
	cut.length = 40.0
	cut.thick = 9.0
	fx.place(cut)
	petals(at, 6.0, 12, 120.0)
	fx.lights.flash(at, Color(1.0, 0.36, 0.62), 90.0, 1.0, 0.16)
