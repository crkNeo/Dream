class_name TdLoveEffects
extends RefCounted
## 慾望的特效：嘴唇、絲帶、愛心、花瓣。偏粉紫，不靠近預告的紅。

const PETAL: Array[Color] = [
	Color(1.0, 0.74, 0.88), Color(1.0, 0.42, 0.7), Color(0.72, 0.16, 0.54)
]

var fx: TdEffects


func _init(effects: TdEffects) -> void:
	fx = effects


## 愛心形的衝擊波。
func heart_burst(at: Vector2, reach: float, seconds: float) -> TdBurst:
	var wave := fx.burst(at, reach, seconds)
	wave.wave.set_shader_parameter("heart", 1.0)
	wave.paint(Color(0.6, 0.06, 0.46), Color(1.0, 0.4, 0.72), Color(1.0, 0.88, 0.95))
	return wave


## 花瓣，慢慢飄下來。
func petals(at: Vector2, spread: float, amount: int, power: float) -> void:
	fx.spray(at, TdSpray.Kind.PETAL, amount, PETAL, {
		spread = spread, speed = Vector2(power * 0.1, power), lift = Vector2(10.0, 40.0),
		rise = Vector2(10.0, 90.0),
	})


## 耳語迷魂出手：主角面前浮出一張大嘴唇。
func whisper_open(at: Vector2, aim: Vector2) -> void:
	Sounds.play(&"whisper")
	var lips := TdLips.new()
	lips.is_big = true
	lips.life = 0.55
	# 浮在主角頭上，不擋前面的敵人。
	lips.lift = 84.0
	lips.position = fx.spot_of(at + aim * 12.0)
	fx.place(lips)
	heart_burst(at, 84.0, 0.45)
	petals(at + aim * 26.0, 14.0, 26, 130.0)
	# 說出口的氣，從嘴邊往前飄。
	fx.spray(at + aim * 10.0, TdSpray.Kind.SMOKE, 7, [PETAL[0], PETAL[1], PETAL[2]], {
		aim = aim.angle(), cone = 0.5, speed = Vector2(40.0, 170.0), lift = Vector2(18.0, 30.0),
		size = Vector2(6.0, 13.0), glow = 0.6,
	})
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
	fx.spray(to, TdSpray.Kind.STAR, 3 + order, [Color.WHITE, PETAL[0], PETAL[1]], {
		speed = Vector2(20.0, 90.0), lift = Vector2(20.0, 40.0),
	})
	fx.stain(to, TdStain.Kind.WARM, 30.0 + order * 6.0, 1.0, Color.BLACK, PETAL[1])
	fx.lights.flash(to, Color(1.0, 0.36, 0.62), 110.0, 0.9, 0.2)


## 著迷滿了：粉紅光柱、大愛心波、頭上長出愛心。
func fall_in_love(enemy: TdEnemy) -> void:
	Sounds.play(&"charm")
	var enemy_spot := enemy.ground
	heart_burst(enemy.ground, 128.0, 0.6)
	var column := fx.pillar(enemy.ground, 24.0, 96.0, 0.6)
	if column != null:
		column.paint(
			Color(0.5, 0.03, 0.24), Color(0.85, 0.12, 0.42),
			Color(1.0, 0.42, 0.68), Color(1.0, 0.9, 0.95)
		)
	petals(enemy.ground, 12.0, 46, 170.0)
	fx.stain(enemy.ground, TdStain.Kind.WARM, 62.0, 1.8, Color.BLACK, PETAL[1])
	# 心跳第二下。
	fx.later(0.2, func() -> void: heart_burst(enemy_spot, 84.0, 0.5))
	fx.spray(enemy.ground, TdSpray.Kind.STAR, 12, [Color.WHITE, PETAL[0], PETAL[1]], {
		speed = Vector2(20.0, 120.0), lift = Vector2(10.0, enemy.tall), stagger = 0.3,
	})
	fx.lights.flash(enemy.ground, Color(1.0, 0.36, 0.62), 210.0, 2.6, 0.35)
	var love := TdLove.new()
	love.host = enemy
	love.add_to_group(TdEffects.GROUP)
	enemy.add_child(love)


## 回神或倒下：愛心碎掉。
func break_love(at: Vector2, tall: float) -> void:
	Sounds.play(&"charm_end")
	fx.burst(at, 46.0, 0.34).shape(TdBurst.Style.SHARD).paint(
		Color(0.5, 0.06, 0.42), Color(1.0, 0.45, 0.74), Color(1.0, 0.9, 0.95)
	)
	fx.spray(at, TdSpray.Kind.GLASS, 22, PETAL, {
		speed = Vector2(20.0, 130.0), lift = Vector2(tall + 20.0, tall + 34.0),
		rise = Vector2(-20.0, 60.0),
	})


## 敵人打到敵人。粉紅色的刀痕，一眼看出不是主角打的。
func betray(at: Vector2, push: Vector2) -> void:
	var cut := TdCut.new()
	cut.position = fx.spot_of(at) + Vector2(0, 1)
	cut.heading = TdMap.to_screen(push)
	cut.tint = Color(1.0, 0.36, 0.74)
	cut.length = 40.0
	cut.thick = 9.0
	fx.place(cut)
	petals(at, 6.0, 12, 120.0)
	fx.flare(at, push, 28.0, Color(1.0, 0.46, 0.76), true)
	fx.lights.flash(at, Color(1.0, 0.36, 0.62), 90.0, 1.0, 0.16)
