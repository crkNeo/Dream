class_name TdLoot
extends Node2D
## 掉在地上的裝備。光柱和名字的顏色就是稀有度，遠遠看得出值不值得過去。

const ICONS := preload("res://art/skills/gear.png")
const HALO := preload("res://data/ui_halo.tres")
const TALL: Array[float] = [0.0, 60.0, 120.0, 160.0]

var item: GearItem
## 這張單的第幾個掉落，重打時才知道撿過了。
var id := ""
var ground := Vector2.ZERO

var _clock := 0.0


static func create(from: GearItem, drop_id: String, at: Vector2) -> TdLoot:
	var loot := TdLoot.new()
	loot.item = from
	loot.id = drop_id
	loot.ground = at
	return loot


func _process(delta: float) -> void:
	_clock += delta
	queue_redraw()


func _draw() -> void:
	var tint := item.tint()
	var seen := minf(_clock * 4.0, 1.0)
	var tall := TALL[item.rarity()] * seen
	var breath := 0.85 + 0.15 * sin(_clock * 3.0)
	draw_texture_rect(HALO, Rect2(-20, -10, 40, 20), false, Color(tint, 0.5 * seen * breath))
	# 光柱：上半截露出來，下半截藏在地下。外面一圈淡的，中間一條亮的。
	for part: Vector2 in [Vector2(16.0, 0.6), Vector2(4.0, 1.0)]:
		draw_texture_rect_region(
			HALO, Rect2(-part.x, -tall, part.x * 2.0, tall), Rect2(0, 0, 128, 64),
			Color(tint, part.y * breath)
		)
	# 光塵沿著光柱往上飄，越稀有越多。
	for index: int in item.rarity() * 4:
		var rise := fposmod(_clock * 0.45 + index * 0.381, 1.0)
		var side := sin(index * 2.4 + _clock * 1.7) * (3.0 + 5.0 * rise)
		var spot := Vector2(side, -rise * tall * 0.8).round()
		draw_rect(Rect2(spot, Vector2.ONE), Color(tint.lightened(0.5), sin(rise * PI) * seen))
	# 剛掉下來彈一下。
	var hop := 14.0 * absf(cos(_clock * 9.0)) * maxf(1.0 - _clock * 2.6, 0.0)
	var box := Rect2(-7, -15.0 - hop, 14, 14)
	draw_texture_rect_region(ICONS, box, Rect2(item.base.icon * 24.0, 0, 24, 24))
	draw_rect(box, Color(tint, 0.9), false, 1.0)
	var font := ThemeDB.fallback_font
	var wide := font.get_string_size(item.base.title, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	var at := Vector2(-wide * 0.5, -19.0)
	draw_string_outline(font, at, item.base.title, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, 4, Color.BLACK)
	draw_string(font, at, item.base.title, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, tint)
