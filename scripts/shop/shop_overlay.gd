class_name ShopOverlay
extends ShopView
## 鋪子平常的畫面資訊：第幾晚、手上有什麼、現在能做什麼。

## 櫃台上攤開的那本帳本，畫面位置。
const LEDGER := Vector2(327, 204)

var shop: Shop


func _ready() -> void:
	visible = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _draw() -> void:
	if shop.is_viewing():
		return
	_draw_stub()
	if shop.hint != "":
		var room := HudArt.width_of(shop.hint) + 40.0
		HudArt.panel(self, &"plate", Rect2(roundf(320.0 - room * 0.5), 333, room, 23))
		HudArt.hint(self, Vector2(320, 349), shop.hint, HudArt.GOLD)
	if is_marked():
		_mark_ledger()
	if shop.near != &"" and not shop.is_busy:
		var spot: Vector2 = shop.spots()[shop.near]
		var at := ShopActor.to_screen(spot) + Vector2(0, -66)
		if shop.near == &"dream":
			at.y -= 28.0
		var text := "%s　%s" % [confirm_name(), shop.label_of(shop.near)]
		var width := HudArt.width_of(text) + 22.0
		at.x = roundf(clampf(at.x, width * 0.5 + 6.0, 634.0 - width * 0.5))
		at.y = roundf(maxf(at.y, 26.0))
		var box := Rect2(at - Vector2(roundf(width * 0.5), 16), Vector2(roundf(width), 24))
		HudArt.panel(self, &"plate", box)
		HudArt.hint(self, Vector2(at.x, at.y), text)


## 數字變長就靠近一點，才不會寫到紙外面。
static func owned_gap(owned: Array[Array]) -> float:
	var used := 0.0
	for thing: Array in owned:
		used += HudArt.width_of(str(thing[1])) + 15.0
	return clampf((130.0 - used) / maxf(owned.size() - 1.0, 1.0), 1.0, 10.0)


## 和夢裡同一張票根：第幾晚，手上有什麼。
func _draw_stub() -> void:
	var at := HudArt.stub(self, Vector2(6, 6), 31.0).position
	write(at + Vector2(0, 15), "第 %d 晚" % Story.night, 15, HudArt.PRINT, serif())
	var owned: Array[Array] = [[&"coin", Story.money], [&"shard", Story.shards]]
	if Story.talent_points > 0:
		owned.append([&"talent", Story.talent_points])
	var left := at.x
	var gap := owned_gap(owned)
	for thing: Array in owned:
		HudArt.put(self, thing[0] as StringName, Vector2(left, at.y + 19.0))
		var count := str(thing[1])
		write(Vector2(left + 15.0, at.y + 29.0), count, 12, HudArt.PRINT)
		left += HudArt.width_of(count) + 15.0 + gap


## 過場時先不出現，不然會比「天賦點 +1」還早。站在帳本旁邊就換成名牌。
func is_marked() -> bool:
	return Story.talent_points > 0 and not shop.is_busy and shop.near != &"ledger"


## 有天賦點沒用，帳本上面浮著一個記號，不用記得去翻。
func _mark_ledger() -> void:
	var at := LEDGER + Vector2(0, sin(clock * 2.5) * 2.0)
	var text := "+%d" % Story.talent_points
	var tip := PackedVector2Array([at + Vector2(-4, 5), at + Vector2(4, 5), at + Vector2(0, 10)])
	draw_colored_polygon(tip, HudArt.INK)
	HudArt.panel(self, &"plate_on", Rect2(at - Vector2(15, 13), Vector2(30, 19)))
	write_center(Rect2(at + Vector2(-15, 1), Vector2(30, 12)), text, 11, HudArt.GOLD)
