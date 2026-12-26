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
	Sounds.play(&"shield")
	var line := TdThread.new()
	line.from = from
	line.to = to
	line.tint = MID
	line.position = TdMap.to_screen(from.lerp(to, 0.5))
	line.z_index = 1
	fx.place(line)
	fx.burst(to, 48.0, 0.4).shape(TdBurst.Style.SOUND).paint(DEEP, MID, HOT)
	fx.spray(to, TdSpray.Kind.STAR, 7, [HOT, MID, DEEP], {
		speed = Vector2(4.0, 40.0), rise = Vector2(30.0, 90.0), stagger = 0.2,
	})
	fx.lights.flash(to, MID, 90.0, 0.9, 0.25)


## 護盾像玻璃罩一樣碎掉，碎片散一地。
func shield_break(at: Vector2, tall: float) -> void:
	Sounds.play(&"crack")
	fx.burst(at, 54.0, 0.36).shape(TdBurst.Style.SHARD).paint(DEEP, MID, HOT)
	fx.spray(at, TdSpray.Kind.GLASS, 26, [HOT, MID, DEEP], {
		spread = 10.0, speed = Vector2(30.0, 170.0), lift = Vector2(4.0, tall + 8.0),
		rise = Vector2(0.0, 90.0),
	})
	fx.book(at, TdFlipbook.Kind.GLASS, 128.0, 0.55, MID, tall * 0.6)
	fx.flare(at, Vector2(1, -1), 34.0, MID, true, tall * 0.6)
	fx.lights.flash(at, MID, 110.0, 1.2, 0.2)


## 鞋砸在地上。
func land(at: Vector2) -> void:
	Sounds.play(&"land")
	fx.burst(at, 42.0, 0.34).shape(TdBurst.Style.DUST).paint(DEEP, MID, HOT)
	fx.dust(at, 14)
	fx.stain(at, TdStain.Kind.BURN, 18.0, 1.2, Color(0.05, 0.04, 0.09), MID)
