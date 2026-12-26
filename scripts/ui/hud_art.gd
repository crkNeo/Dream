class_name HudArt
extends Resource
## 介面圖集和共用的畫法：夢裡的 HUD、暫停、鋪子的每個畫面都用這套。
## 寫著字的是紙（page），能按的是牌子（button），放東西的是木頭（wood、recess），
## 按鍵一律是鍵帽（cap、hint），選到的一律是亮銅框（picked）。
## 圖和位置由 tools/bake/hud.py 產生。

## 換行照中文的規矩：標點不放在行首，數字和英文不拆開。
const BREAKS := (
	TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
)
const TEXT := Color(0.95, 0.92, 0.86)
const DIM := Color(0.95, 0.92, 0.86, 0.66)
const GOLD := Color(1.0, 0.85, 0.5)
const BLUE := Color(0.76, 0.88, 1.0)
const INK := Color(0.075, 0.05, 0.105)
const PAGE := Color(0.87, 0.79, 0.62)
const PRINT := Color(0.25, 0.13, 0.18)
const PRINT_RED := Color(0.66, 0.12, 0.14)
const PRINT_BLUE := Color(0.12, 0.32, 0.40)
const BRASS := Color(0.80, 0.57, 0.25)
const LIGHT := Color(1.0, 0.87, 0.55)
## 提燈圖裡玻璃的上緣、下緣和左右，單位是像素。
const GLASS := Rect2(6, 19, 40, 42)
## 睡意剩不到這麼多，退掉的那一段會透出天亮的光。
const WAKING := 0.3
## 九宮格的邊有多寬，和 hud.py 畫的一樣。
const EDGES: Dictionary[StringName, int] = {
	&"page": 8, &"wood": 8, &"recess": 6, &"plate": 6, &"plate_on": 6, &"key": 5, &"cover": 12,
	&"slot": 4,
}
## 沒選到的紙暗一點，選到的才跳出來。
const SHADED := Color(0.76, 0.72, 0.74)
## 提示裡哪些字是按鍵。
const KEY_WORDS := (
	"左搖桿|往下推|往下(?=　)|上推|左鍵|右鍵|WASD|A／D|Esc|Back|Tab|RB|RT"
	+ "|(?<![A-Za-z0-9])[A-Z](?![A-Za-z0-9])"
)

static var _pack: HudArt
static var _styles: Dictionary[StringName, StyleBoxTexture] = {}
static var _keys: RegEx

@export var atlas: Texture2D
@export var spots: Dictionary[StringName, Rect2] = {}


static func spot(title: StringName) -> Rect2:
	if _pack == null:
		_pack = load("res://data/hud_art.tres") as HudArt
	return _pack.spots[title]


static func put(on: CanvasItem, title: StringName, at: Vector2, tint := Color.WHITE) -> void:
	var source := spot(title)
	on.draw_texture_rect_region(_pack.atlas, Rect2(at, source.size), source, tint)


## 左右、上下翻過來。
static func put_flipped(on: CanvasItem, title: StringName, at: Vector2, flip: Vector2) -> void:
	var source := spot(title)
	on.draw_texture_rect_region(_pack.atlas, Rect2(at, source.size * flip), source)


## 橫著或直著鋪滿，最後一塊切到剛好。
static func tile(on: CanvasItem, title: StringName, box: Rect2, tint := Color.WHITE) -> void:
	var source := spot(title)
	var at := box.position
	while at.y < box.end.y:
		while at.x < box.end.x:
			var part := (box.end - at).min(source.size)
			on.draw_texture_rect_region(
				_pack.atlas, Rect2(at, part), Rect2(source.position, part), tint
			)
			at.x += source.size.x
		at = Vector2(box.position.x, at.y + source.size.y)


## 裝著夜色的提燈。ratio 是還剩多少睡意，trail 是剛剛還有多少。
static func lantern(on: CanvasItem, at: Vector2, ratio: float, trail: float, clock: float) -> void:
	put(on, &"lantern_back", at)
	var top := roundf(GLASS.end.y - GLASS.size.y * ratio)
	var before := roundf(GLASS.end.y - GLASS.size.y * trail)
	var dawn := spot(&"lantern_dawn")
	if ratio < WAKING:
		var power := (0.55 + sin(clock * 5.0) * 0.12) * (1.0 - ratio / WAKING * 0.5)
		put(on, &"lantern_dawn", at, Color(1, 1, 1, power))
	if before < top:
		var gone := Rect2(0, before, dawn.size.x, top - before)
		on.draw_texture_rect_region(
			_pack.atlas, Rect2(at + gone.position, gone.size),
			Rect2(dawn.position + gone.position, gone.size)
		)
	if ratio > 0.0:
		_night(on, at, top, clock)
	put(on, &"lantern_front", at)


static func _night(on: CanvasItem, at: Vector2, top: float, clock: float) -> void:
	var night := spot(&"lantern_night")
	# 一直行一直行畫，水面才會輕輕晃。
	for x: int in range(int(GLASS.position.x), int(GLASS.end.x)):
		var edge := top + roundf(sin(clock * 2.2 + x * 0.32) * 1.2)
		edge = clampf(edge, GLASS.position.y, GLASS.end.y - 1.0)
		var column := Rect2(x, edge, 1, GLASS.end.y - edge)
		on.draw_texture_rect_region(
			_pack.atlas, Rect2(at + column.position, column.size),
			Rect2(night.position + column.position, column.size)
		)
		var line := Rect2(x, edge, 1, 1)
		on.draw_texture_rect_region(
			_pack.atlas, Rect2(at + line.position, line.size),
			Rect2(night.position + line.position, line.size), Color(2.4, 2.4, 1.8)
		)
	var moon := Vector2(29, clampf(top - 5.0 + roundf(sin(clock * 1.3) * 1.0), 21.0, 51.0))
	put(on, &"moon", at + moon)


## 撕下來的票根。回傳可以寫字的範圍。
static func stub(on: CanvasItem, at: Vector2, inside: float) -> Rect2:
	var top := spot(&"stub_top").size
	put(on, &"stub_top", at)
	tile(on, &"stub_mid", Rect2(at + Vector2(0, top.y), Vector2(top.x, inside)))
	put(on, &"stub_end", at + Vector2(0, top.y + inside))
	return Rect2(at + Vector2(8, 6), Vector2(top.x - 16.0, inside + 4.0))


static func stub_size(inside: float) -> Vector2:
	var top := spot(&"stub_top").size
	return Vector2(top.x, top.y + inside + spot(&"stub_end").size.y)


## 四個銅角的框。
static func frame(on: CanvasItem, box: Rect2) -> void:
	on.draw_rect(box.grow(1.5), INK, false, 3.0)
	on.draw_rect(box.grow(1.5), BRASS, false, 1.0)
	var size := spot(&"corner").size
	var outer := box.grow(3.0)
	for flip: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		var at := outer.position
		at.x = at.x if flip.x > 0.0 else outer.end.x - size.x
		at.y = at.y if flip.y > 0.0 else outer.end.y - size.y
		put_flipped(on, &"corner", at, flip)


static func tray(on: CanvasItem, box: Rect2, tint := Color.WHITE) -> void:
	var side := spot(&"tray_left").size.x
	var middle := Rect2(box.position + Vector2(side, 0), box.size - Vector2(side * 2.0, 0))
	tile(on, &"tray_mid", middle, tint)
	put(on, &"tray_left", box.position, tint)
	put(on, &"tray_right", Vector2(box.end.x - side, box.position.y), tint)


## 有黑邊的字，疊在什麼顏色的地面上都看得到。
static func say(on: CanvasItem, at: Vector2, text: String, tint := TEXT, font_size := 12) -> float:
	var font := ThemeDB.fallback_font
	var left := HORIZONTAL_ALIGNMENT_LEFT
	on.draw_string_outline(font, at, text, left, -1, font_size, 4, Color(INK, tint.a * 0.9))
	on.draw_string(font, at, text, left, -1, font_size, tint)
	return width_of(text, font_size)


static func width_of(text: String, font_size := 12) -> float:
	return ThemeDB.fallback_font.get_string_size(text, 0, -1, font_size).x


## 寫在這塊的正中間，box 的上緣是字的底線。太長會切掉，不會寫到框外面。
static func center(
	on: CanvasItem, box: Rect2, text: String, font_size: int, tint := TEXT, font: Font = null
) -> void:
	var used := font if font != null else ThemeDB.fallback_font
	var middle := HORIZONTAL_ALIGNMENT_CENTER
	on.draw_string(used, box.position, text, middle, box.size.x, font_size, tint)


## 紙上的字，沒有黑邊。
static func print_on(
	on: CanvasItem, at: Vector2, text: String, font_size: int, tint := PRINT
) -> void:
	on.draw_string(
		ThemeDB.fallback_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, tint
	)


# --- 鋪子的畫面共用的零件 -------------------------------------------------


## 會變大小的零件：四角不動，邊和中間重複鋪。
static func panel(on: CanvasItem, title: StringName, box: Rect2, tint := Color.WHITE) -> void:
	if not _styles.has(title):
		var made := StyleBoxTexture.new()
		made.region_rect = spot(title)
		made.texture = _pack.atlas
		made.set_texture_margin_all(EDGES[title])
		made.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
		made.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
		_styles[title] = made
	_styles[title].modulate_color = tint
	on.draw_style_box(_styles[title], box)


## 選到的東西外面那圈光和亮銅框。所有畫面都用這一種。
static func picked(on: CanvasItem, box: Rect2) -> void:
	_halo(on, box.grow(2.0))
	on.draw_rect(box.grow(1.5), INK, false, 3.0)
	on.draw_rect(box.grow(1.0), LIGHT, false, 2.0)


static func _halo(on: CanvasItem, box: Rect2) -> void:
	for ring: int in 4:
		on.draw_rect(box.grow(ring + 0.5), Color(GOLD, 0.34 - ring * 0.08), false, 1.0)


## 能按的牌子。flash 是剛按下去亮的那一下。
static func button(on: CanvasItem, box: Rect2, is_on: bool, light := 1.0, flash := 0.0) -> void:
	if is_on:
		_halo(on, box)
	panel(on, &"plate_on" if is_on else &"plate", box, Color(light, light, light))
	if is_on and flash > 0.0:
		on.draw_rect(box.grow(-3.0), Color(GOLD, 0.5 * flash))


## 一個鍵帽，at 是字的底線。回傳多寬。
static func cap(on: CanvasItem, at: Vector2, title: String, font_size := 11) -> float:
	var wide := _cap_width(title, font_size)
	panel(on, &"key", Rect2(at - Vector2(0, 12), Vector2(wide, 17)))
	var left := (wide - width_of(title, font_size)) * 0.5
	print_on(on, at + Vector2(left, -0.5), title, font_size)
	return wide


static func _cap_width(title: String, font_size: int) -> float:
	return maxf(roundf(width_of(title, font_size)) + 7.0, 17.0)


## 按鍵提示，置中寫一行。字裡的按鍵會自己畫成鍵帽。
static func hint(on: CanvasItem, at: Vector2, words: String, tint := TEXT, font_size := 12) -> void:
	if _keys == null:
		_keys = RegEx.create_from_string(KEY_WORDS)
	var parts: Array[Array] = []
	var from := 0
	for found: RegExMatch in _keys.search_all(words):
		_add_words(parts, words.substr(from, found.get_start() - from), font_size)
		var key := found.get_string()
		parts.append([key, true, _cap_width(key, 11)])
		from = found.get_end()
	_add_words(parts, words.substr(from), font_size)
	var wide := 0.0
	for part: Array in parts:
		wide += part[2] as float
	var spot_now := Vector2(roundf(at.x - wide * 0.5), at.y)
	for part: Array in parts:
		if part[1]:
			cap(on, spot_now, part[0] as String)
		else:
			say(on, spot_now + Vector2(4, 0), part[0] as String, tint, font_size)
		spot_now.x += part[2] as float


## 鍵帽後面的空白不用那麼寬，兩組提示之間的才要。
static func _add_words(parts: Array[Array], words: String, font_size: int) -> void:
	if words == "":
		return
	var gap := 14.0 if words.ends_with("　　") else 0.0
	words = words.trim_prefix("　").trim_suffix("　　")
	parts.append([words, false, width_of(words, font_size) + 8.0 + gap])


## 裝著夢的玻璃罐。tint 全透明就是空罐子。
static func jar(on: CanvasItem, at: Vector2, tint: Color, light := 1.0) -> void:
	var shade := Color(light, light, light)
	put(on, &"jar_back", at, shade)
	if tint.a > 0.0:
		put(on, &"jar_glow", at, tint * shade)
	put(on, &"jar_front", at, Color(shade, 0.9 if tint.a > 0.0 else 0.45))


## 深色底上的顏色寫到紙上會看不清楚，換成同一個色相的墨水。
static func ink_of(tint: Color) -> Color:
	return Color.from_hsv(tint.h, clampf(tint.s * 1.7, 0.0, 0.9), 0.42)
