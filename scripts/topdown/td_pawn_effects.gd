class_name TdPawnEffects
extends RefCounted
## 三招基礎技能的特效：當票青綠、鈴黃銅、章墨藍。都避開紅色，不和攻擊預告混在一起。

const PAPER: Array[Color] = [Color(1.0, 0.95, 0.8), Color(0.86, 0.78, 0.6), Color(0.4, 0.9, 0.8)]
const BRASS: Array[Color] = [Color(1.0, 0.9, 0.55), Color(1.0, 0.74, 0.3), Color(0.8, 0.5, 0.2)]
const SILVER: Array[Color] = [Color(0.95, 1.0, 1.0), Color(0.72, 0.86, 0.95), Color(1.0, 0.96, 0.7)]
const SHARDS: Array[Color] = [Color(0.62, 1.0, 0.72), Color(0.3, 0.78, 0.55), Color(0.92, 1.0, 0.9)]
const INK: Array[Color] = [Color(0.36, 0.55, 1.0), Color(0.2, 0.3, 0.85), Color(0.75, 0.86, 1.0)]

var fx: TdEffects

var _sounds: Dictionary[String, AudioStreamPlayer] = {}


func _init(effects: TdEffects) -> void:
	fx = effects


func stick(at: Vector2) -> void:
	_scatter(at, PAPER, 5, 90.0)


func flutter(at: Vector2) -> void:
	_scatter(at, PAPER, 6, 50.0)


## 引爆。票越多越亮，但光圈不大，因為只傷被黏的那一隻。
func tear(at: Vector2, count: int) -> void:
	var wave := fx.burst(at, 20.0 + 8.0 * count, 0.36)
	wave.paint(Color(0.04, 0.34, 0.36), Color(0.3, 0.9, 0.8), Color(1.0, 0.98, 0.86))
	_scatter(at, PAPER, 16 * count, 210.0)
	fx.lights.flash(at, Color(0.45, 1.0, 0.88), 90.0 + 34.0 * count, 1.2 + 0.4 * count, 0.22)


## 兩圈聲波，第二響亮一點。
func ring(at: Vector2, reach: float, is_echo: bool) -> void:
	for part: float in [1.3, 0.8]:
		var wave := fx.burst(at, reach * part, 0.5 if part > 1.0 else 0.34)
		wave.paint(Color(0.42, 0.22, 0.04), Color(1.0, 0.7, 0.26), Color(1.0, 0.95, 0.75))
	for index: int in 28:
		var way := Vector2.from_angle(TAU * index / 28.0)
		var spark := fx.add_spark(at + way * 14.0, BRASS.pick_random(), randf_range(0.25, 0.5))
		spark.speed = way * randf_range(190.0, 330.0)
		spark.lift = randf_range(3.0, 12.0)
		spark.rise = randf_range(10.0, 50.0)
	fx.lights.flash(at, Color(1.0, 0.8, 0.42), 200.0, 2.4 if is_echo else 1.9, 0.28)
	_play("bell", 1.0 if is_echo else 1.25)


## 章落地：印子、衝擊波、墨水濺出來。
func press(at: Vector2, reach: float) -> void:
	var seal := TdSeal.new()
	seal.reach = reach
	seal.position = fx.spot_of(at)
	fx.place(seal)
	var wave := fx.burst(at, reach * 2.1, 0.42)
	wave.paint(Color(0.05, 0.1, 0.5), Color(0.34, 0.52, 1.0), Color(0.9, 0.95, 1.0))
	fx.dust(at, 26)
	_scatter(at, INK, 40, 260.0)
	fx.lights.flash(at, Color(0.5, 0.66, 1.0), 230.0, 2.6, 0.25)
	_play("stamp", 0.8)


## 鬧鐘震一次：地面揚塵，一圈比一圈大、比一圈低沉。
func quake(at: Vector2, reach: float, beat: int) -> void:
	var wave := fx.burst(at, reach * 1.25, 0.36)
	wave.paint(Color(0.2, 0.28, 0.36), Color(0.74, 0.88, 0.96), Color(1.0, 1.0, 0.94))
	fx.dust(at, 12 + 8 * beat)
	for index: int in 18:
		var way := Vector2.from_angle(TAU * index / 18.0)
		var spark := fx.add_spark(at + way * reach * 0.6, SILVER.pick_random(), randf_range(0.2, 0.45))
		spark.speed = way * randf_range(60.0, 140.0)
		spark.lift = 2.0
		spark.rise = randf_range(40.0, 110.0)
	fx.lights.flash(at, Color(0.84, 0.94, 1.0), reach * 1.8, 0.9 + 0.2 * beat, 0.18)
	_play("bell", 1.7 - 0.2 * beat)


## 倒下爆開：淡綠的碎片往外噴。
func blast(at: Vector2, reach: float) -> void:
	var wave := fx.burst(at, reach * 1.2, 0.34)
	wave.paint(Color(0.05, 0.3, 0.18), Color(0.4, 0.9, 0.6), Color(0.95, 1.0, 0.9))
	_scatter(at, SHARDS, 26, 300.0)
	fx.lights.flash(at, Color(0.55, 1.0, 0.7), 150.0, 1.7, 0.2)
	_play("stamp", 1.5)


func _scatter(at: Vector2, colors: Array[Color], amount: int, speed: float) -> void:
	for index: int in amount:
		var way := Vector2.from_angle(randf() * TAU)
		var spark := fx.add_spark(at + way * 4.0, colors.pick_random(), randf_range(0.25, 0.7))
		spark.speed = way * randf_range(speed * 0.2, speed)
		spark.lift = randf_range(8.0, 26.0)
		spark.rise = randf_range(20.0, 110.0)
		spark.size = randf_range(1.0, 3.0)


## 先借鋪子的暫用音效，換音高來區分。
func _play(title: String, pitch: float) -> void:
	if not _sounds.has(title):
		var player := AudioStreamPlayer.new()
		player.stream = load("res://art/sound/%s.wav" % title) as AudioStream
		player.volume_db = -6.0
		fx.add_child(player)
		_sounds[title] = player
	_sounds[title].pitch_scale = pitch
	_sounds[title].play()
