class_name TdMobEffects
extends RefCounted
## 共用怪的特效：護盾、丟來的鞋落地。

const DEEP := Color(0.2, 0.16, 0.7)
const MID := Color(0.55, 0.5, 1.0)
const HOT := Color(0.94, 0.94, 1.0)

var fx: TdEffects


func _init(effects: TdEffects) -> void:
	fx = effects


## 傘下拉出一條光，罩到同伴身上。
func shield_up(from: Vector2, to: Vector2) -> void:
	var line := TdThread.new()
	line.from = from
	line.to = to
	line.tint = MID
	line.position = TdMap.to_screen(from.lerp(to, 0.5))
	line.z_index = 1
	fx.place(line)
	fx.burst(to, 44.0, 0.35).paint(DEEP, MID, HOT)
	fx.lights.flash(to, MID, 90.0, 0.9, 0.25)


## 護盾碎掉。
func shield_break(at: Vector2, tall: float) -> void:
	fx.burst(at, 50.0, 0.3).paint(DEEP, MID, HOT)
	for index: int in 20:
		var way := Vector2.from_angle(randf() * TAU)
		var spark := fx.add_spark(at + way * 8.0, MID if index % 2 == 0 else HOT, 0.5)
		spark.speed = way * randf_range(30.0, 150.0)
		spark.lift = randf_range(6.0, tall)
		spark.rise = randf_range(-10.0, 60.0)
		spark.size = randf_range(1.0, 3.0)


func land(at: Vector2) -> void:
	fx.burst(at, 40.0, 0.25).dim(0.6)
	fx.dust(at, 10)
