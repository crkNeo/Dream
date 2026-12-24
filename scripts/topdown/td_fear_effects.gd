class_name TdFearEffects
extends RefCounted
## 恐懼的特效：巨嘴、黑影、手、刀痕。

const BONE: Array[Color] = [Color(1.0, 0.96, 0.84), Color(0.86, 0.78, 0.66)]

var fx: TdEffects


func _init(effects: TdEffects) -> void:
	fx = effects


## 碎牙散射：主角面前張開一張大嘴，用力咬合，牙齒從裡面噴出來。
func jaws(at: Vector2, aim: Vector2) -> void:
	for index: int in 7:
		var part := index / 3.0 - 1.0
		var way := aim.rotated(part * 0.95)
		for is_upper: bool in [false, true]:
			var tooth := TdJaw.new()
			tooth.is_upper = is_upper
			tooth.column = 1 if absf(part) < 0.2 or absf(part) > 0.9 else 0
			tooth.size = 1.15 - absf(part) * 0.35
			tooth.position = fx.spot_of(at + way * (40.0 - absf(part) * 6.0))
			fx.place(tooth)


## 牙齒噴出去的那一刻。
func spit(at: Vector2, aim: Vector2) -> void:
	var wave := fx.burst(at, 150.0, 0.42, aim.angle(), 0.62)
	wave.paint(Color(0.45, 0.16, 0.8), Color(0.95, 0.55, 0.5), Color(1.0, 0.9, 0.74))
	for index: int in 46:
		var way := aim.rotated(randfn(0.0, 0.42))
		var color: Color = BONE.pick_random() if index % 3 != 0 else TdEffects.INK.pick_random()
		var spark := fx.add_spark(at + aim * 30.0, color, randf_range(0.25, 0.75))
		spark.speed = way * randf_range(80.0, 520.0)
		spark.lift = randf_range(8.0, 30.0)
		spark.rise = randf_range(20.0, 150.0)
		spark.size = randf_range(1.0, 3.9)
	fx.lights.flash(at + aim * 34.0, Color(1.0, 0.8, 0.6), 190.0, 2.0, 0.2)


## 黑影落地：黑柱沖天、衝擊波、一圈手伸出來。
func open_shadow(at: Vector2, reach: float, seconds: float) -> void:
	fx.burst(at, reach * 1.7, 0.55)
	fx.pillar(at, reach * 0.55, 118.0, 0.45)
	fx.ink(at, reach * 0.8, 50)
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
	fx.hand(at + Vector2(-5, -5), 0.0, 0.55, 1.0)
	fx.ink(at, 9.0, 8)


## 恐慌傳出去的那一刻，倒下的敵人炸開。
func erupt(at: Vector2) -> void:
	fx.burst(at, 96.0, 0.45)
	fx.pillar(at, 20.0, 84.0, 0.5)
	fx.lights.flash(at, Color(0.66, 0.36, 1.0), 200.0, 2.6, 0.3)


## 貼背追擊收刀：砍過的地方同時炸開一個叉。
func finish_chase(spots: Array[Vector2]) -> void:
	for spot: Vector2 in spots:
		# 四個地方同時炸，單個要小一點，才不會洗掉紅色預告。
		var wave := fx.burst(spot, 58.0, 0.4)
		wave.dim(0.55 if Feel.flash_enabled else 0.25)
		fx.pillar(spot, 13.0, 66.0, 0.4)
		for turn: float in [0.8, -0.8]:
			var cut := TdCut.new()
			cut.position = fx.spot_of(spot) + Vector2(0, 1)
			cut.tilt = turn
			cut.length = 54.0
			cut.thick = 9.0
			fx.place(cut)
		fx.ink(spot, 8.0, 14)
		fx.lights.flash(spot, Color(0.7, 0.42, 1.0), 150.0, 2.4, 0.22)


## 牙齒碎在敵人或牆上。
func chip(at: Vector2, heading: Vector2) -> void:
	var wave := fx.burst(at, 30.0, 0.22)
	wave.paint(Color(0.5, 0.2, 0.85), Color(1.0, 0.72, 0.5), Color(1.0, 0.98, 0.9))
	for index: int in 11:
		var spark := fx.add_spark(at, BONE.pick_random(), randf_range(0.2, 0.45))
		spark.speed = -heading.rotated(randfn(0.0, 0.9)) * randf_range(20.0, 190.0)
		spark.lift = randf_range(12.0, 20.0)
		spark.size = randf_range(1.0, 3.0)
		spark.rise = randf_range(20.0, 80.0)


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
	var cut := TdCut.new()
	cut.position = TdMap.to_screen(target) + Vector2(0, 1)
	cut.heading = TdMap.to_screen(target - to)
	cut.from = TdMap.to_screen(from - target)
	cut.to = TdMap.to_screen(to - target)
	fx.place(cut)
	fx.ink(from, 9.0, 18)
	fx.burst(target, 46.0, 0.25)
	# 連續四刀，每刀只微微亮，重的留給收刀。
	fx.lights.flash(target, Color(0.66, 0.4, 1.0), 120.0, 0.9, 0.18)
