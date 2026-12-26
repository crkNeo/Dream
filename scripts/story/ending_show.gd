class_name EndingShow
extends Control
## 結局。回家：把一路上的東西一件一件放在桌上。掌櫃：把它們一件一件掛回牆上。
## 只演出，不動存檔裡的東西；看完回到第十晚開門前，可以再選別的。

enum Stage { DOOR, THINGS, LAMP, CARDS, DONE }

## 沒有底框的大圖，順序就是客人的順序。
const THINGS := preload("res://art/story/things.png")
const SHOP_ROOM := preload("res://art/shop/room_night.png")
## 最後那張大圖：他把燈放在桌上；掌櫃站在櫃台後面，等下一個人。
const HOME_ART := preload("res://art/story/home.jpg")
const KEEPER_ART := preload("res://art/story/keeper.jpg")
const CELL := 256.0
const DARK := Color(0.02, 0.014, 0.03)
const KEEPER_TINT := Color(1.0, 0.87, 0.55)
const GUEST_TINT := Color(1.0, 0.82, 0.68)
const LAST_WORD := "哥，我到了。"
const DOOR_TIME := 4.2
## 回家先看到他開門時的臉，再換他看到你。
const HIS_FACE := 3.6
const DROP_TIME := 0.55
const CARD_TIME := 5.0
const BAND := Rect2(0, 296, 640, 64)
## 每件東西至少看這麼久，才能放下一件。
const LEAST := 1.6
## 桌上的位置，左右錯開。
const TABLE: Array[Vector2] = [
	Vector2(186, 214), Vector2(276, 226), Vector2(358, 210), Vector2(444, 226),
	Vector2(160, 278), Vector2(250, 300), Vector2(396, 294), Vector2(486, 284),
]

var is_home := true
var stage := Stage.DOOR
## 要放的東西，照遇到的順序：客人 id。
var things: Array[StringName] = []
var placed := 0
var _time := 0.0
var _clock := 0.0
var _cards: Array[String] = []
var _card := 0
var _halo := ComicPanel.make_halo()


static func begin(kind: StringName) -> void:
	Story.ending = kind
	Story.travel(Story.ENDING)


## 記下看過的結局，回到做決定之前。
static func finish(back_to := Story.Phase.FREE) -> void:
	if String(Story.ending) not in Story.endings:
		Story.endings.append(String(Story.ending))
	Story.ending = &""
	Story.phase = back_to
	if back_to == Story.Phase.FREE:
		Story.job = null
		Story.offered = null
	Story.save()
	Story.travel(Story.SHOP)


func _ready() -> void:
	Story.set_crisp(true)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	RenderingServer.set_default_clear_color(DARK)
	is_home = Story.ending != &"keeper"
	for who: StringName in Commission.MAINS:
		if Commission.legend_of(who) != &"" and Story.fate_of(who) >= 0:
			things.append(who)
	_cards = EndLines.home_cards() if is_home else EndLines.keeper_cards()
	Sounds.set_dreaming(false)
	Sounds.scene(&"air_shop", &"song_end")


func _unhandled_input(event: InputEvent) -> void:
	if ShopView.is_confirm(event):
		press()


## 放下一件，或換下一張字。
func press() -> void:
	match stage:
		Stage.THINGS:
			if placed == 0 or _time >= LEAST:
				if placed < things.size():
					placed += 1
					_time = 0.0
				else:
					_next(Stage.LAMP)
		Stage.CARDS:
			if _time > 1.2:
				_time = maxf(_time, CARD_TIME)


func _next(to: Stage) -> void:
	stage = to
	_time = 0.0


func _process(delta: float) -> void:
	var before := _time
	_time += delta
	_clock += delta
	match stage:
		Stage.DOOR:
			if _time >= DOOR_TIME + (HIS_FACE if is_home else 0.0):
				_next(Stage.THINGS if not things.is_empty() else Stage.LAMP)
		Stage.THINGS:
			if placed > 0 and before < DROP_TIME and _time >= DROP_TIME:
				Sounds.play(&"place", 0.8 + 0.05 * placed)
		Stage.LAMP:
			if _time >= 6.4:
				_next(Stage.CARDS)
		Stage.CARDS:
			if _time >= CARD_TIME + 0.8:
				_card += 1
				_time = 0.0
				if _card >= _cards.size():
					_next(Stage.DONE)
					finish()
	queue_redraw()


# --- 畫面 -----------------------------------------------------------------


func _draw() -> void:
	draw_rect(Rect2(0, 0, 640, 360), DARK)
	match stage:
		Stage.DOOR:
			_draw_door()
		Stage.THINGS:
			_draw_place()
		Stage.LAMP:
			_draw_place()
			_draw_art(smoothstep(0.0, 1.4, _time), 0.0)
			_draw_last_word()
		Stage.CARDS:
			_draw_card()


## 門打開：先是他，再來是你。只有他看得到你的臉。
func _draw_door() -> void:
	var is_him := is_home and _time < HIS_FACE
	var time := _time if is_him or not is_home else _time - HIS_FACE
	var last := HIS_FACE if is_him else DOOR_TIME
	var fade := smoothstep(0.2, 1.3, time) * (1.0 - smoothstep(last - 0.7, last, time))
	if not is_home:
		# 門關上，只剩門縫下的一條光。
		var wide := 90.0 * (1.0 - smoothstep(0.4, 2.0, _time)) + 2.0
		draw_rect(Rect2(320.0 - wide * 0.5, 60, wide, 236), Color(1.0, 0.76, 0.42, fade * 0.9))
		_glow(Vector2(320, 300), 150.0, Color(1.0, 0.7, 0.36, fade * 0.3))
		return
	_glow(Vector2(320, 170), 260.0, Color(1.0, 0.7, 0.36, fade * 0.4))
	var who := "brother_tears" if is_him else "keeper"
	var face := ShopView.smooth("res://art/portraits/%s.png" % who)
	var tall := 330.0
	var wide_face := tall * face.get_width() / face.get_height()
	var box := Rect2(320.0 - wide_face * 0.5, 40.0 - time * 3.0, wide_face, tall)
	draw_texture_rect(face, box, false, Color(1.0, 0.93, 0.84, fade))
	# 肩膀被圖邊切掉，兩側淡進黑裡，像從門縫裡看到的。
	draw_rect(Rect2(0, 0, box.position.x, 360), DARK)
	draw_rect(Rect2(box.end.x, 0, 640.0 - box.end.x, 360), DARK)
	var none := Color(DARK, 0.0)
	for side: Array in [[box.position.x - 1.0, 60.0], [box.end.x + 1.0, -60.0]]:
		var edge := side[0] as float
		var inner := edge + (side[1] as float)
		draw_polygon(
			PackedVector2Array([
				Vector2(edge, 0), Vector2(inner, 0), Vector2(inner, 360), Vector2(edge, 360),
			]), PackedColorArray([DARK, none, none, DARK])
		)


func _glow(at: Vector2, reach: float, tint: Color) -> void:
	var box := Rect2(at - Vector2.ONE * reach, Vector2.ONE * reach * 2.0)
	draw_texture_rect(_halo, box, false, tint)


func _draw_place() -> void:
	var fade := smoothstep(0.0, 1.0, _time) if placed == 0 and stage == Stage.THINGS else 1.0
	if is_home:
		_draw_table(fade)
	else:
		_draw_wall(fade)
	for index: int in placed:
		_draw_thing(index)
	_draw_slots(fade)
	if stage == Stage.THINGS and placed > 0:
		_draw_words()
	if stage == Stage.THINGS and (placed == 0 or _time > LEAST):
		var key := "B" if InputSetup.using_pad else "F"
		var act := "放下" if is_home else "掛回去"
		var words := "%s　%s" % [key, act if placed < things.size() else "最後，那盞燈"]
		_center(346.0, words, 13, Color(HudArt.GOLD, 0.7 + 0.3 * sin(_clock * 4.0)))


func _draw_table(fade: float) -> void:
	for plank: int in 7:
		var top := 170.0 + plank * 28.0
		var part := plank / 6.0
		var wood := Color(0.24, 0.14, 0.11).lerp(Color(0.36, 0.22, 0.15), part)
		var inset := 70.0 * (1.0 - part)
		draw_colored_polygon(PackedVector2Array([
			Vector2(40.0 + inset, top), Vector2(600.0 - inset, top),
			Vector2(600.0 - inset + 12.0, top + 27.0), Vector2(40.0 + inset - 12.0, top + 27.0),
		]), Color(wood, fade))
		for grain: int in 5:
			var at := Vector2(110.0 + inset + fmod(grain * 97.0 + plank * 53.0, 400.0), top + 9 + grain * 3)
			draw_line(at, at + Vector2(40.0 + grain * 9.0, 0), Color(0.16, 0.09, 0.08, 0.5 * fade), 1.0)
	# 門口那盞燈從左上照進來。
	_glow(Vector2(320, 236), 300.0, Color(1.0, 0.68, 0.34, 0.34 * fade))


## 鋪子的牆：一排釘子，東西一件一件掛回去。
func _draw_wall(fade: float) -> void:
	draw_texture(SHOP_ROOM, Vector2.ZERO, Color(0.34, 0.32, 0.42, fade))
	WoodFrame.draw(self, Rect2(96, 162, 448, 184), false, Color(1, 1, 1, fade))
	_glow(Vector2(320, 240), 240.0, Color(0.5, 0.6, 1.0, 0.18 * fade))


func _spot(index: int) -> Vector2:
	if is_home:
		return TABLE[index]
	return Vector2(170.0 + 100.0 * (index % 4), 218.0 + 72.0 * floorf(index / 4.0))


func _draw_thing(index: int) -> void:
	var fall := 1.0 if index < placed - 1 else clampf(_time / DROP_TIME, 0.0, 1.0)
	var at := _spot(index)
	var lift := (1.0 - fall * fall) * 90.0
	var is_given := TdHome.remembers(things[index])
	if is_home:
		draw_set_transform(at, 0.0, Vector2(1.0, 0.4))
		draw_circle(Vector2(0, 40), 24.0 * fall, Color(0.0, 0.0, 0.02, 0.4 * fall))
		draw_set_transform(Vector2.ZERO)
	else:
		draw_rect(Rect2(at.x - 1.0, at.y - 34.0, 3, 5), HudArt.BRASS)
	if is_home and is_given and index == placed - 1:
		_glow(at, 70.0, Color(1.0, 0.8, 0.5, 0.5 * fall))
	var box := Rect2(at - Vector2(36, 50 + lift), Vector2(72, 72))
	draw_texture_rect_region(THINGS, box, _cell_of(index), Color(1, 1, 1, fall))


func _cell_of(index: int) -> Rect2:
	var column := Commission.MAINS.keys().find(things[index])
	return Rect2(column * CELL, 0, CELL, CELL)


## 身上的格子，放下一件就空一格。
func _draw_slots(fade: float) -> void:
	var left := 320.0 - things.size() * 19.0
	for index: int in things.size():
		var box := Rect2(left + index * 38.0, 26, 34, 34)
		draw_rect(box, Color(HudArt.INK, 0.9 * fade))
		draw_rect(box, Color(HudArt.BRASS, (0.35 if index < placed else 1.0) * fade), false, 1.0)
		if index < placed:
			continue
		draw_texture_rect_region(THINGS, box.grow(-2.0), _cell_of(index), Color(1, 1, 1, fade))


## 送的人會說話。撿來的沒有聲音，主角自己把那晚的話再說一次。
func _draw_words() -> void:
	var who := things[placed - 1]
	var is_given := TdHome.remembers(who)
	var base := Gear.find_legend(Commission.legend_of(who), is_given)
	_center(94.0, base.title, 13, Color(HudArt.BRASS, minf(_time * 2.0, 1.0)))
	if not is_home:
		# 掛回牆上，誰都不會出聲。
		return
	var words := EndLines.GIVEN[who] if is_given else EndLines.SPOKEN[who]
	var tint := GUEST_TINT if is_given else KEEPER_TINT
	var shown := words.left(floori(maxf(_time - DROP_TIME, 0.0) * 13.0))
	if shown != "":
		var name := Commission.PLANS[who][0] as String if is_given else "你"
		_center(118.0, name, 12, Color(tint, 0.65))
		_center(142.0, shown, 18, tint, words)


## 最後的大圖，鏡頭很慢很慢地靠近。part 是字卡走到哪裡，0 到 1。
func _draw_art(fade: float, part: float) -> void:
	var picture := HOME_ART if is_home else KEEPER_ART
	var size_now := Vector2(640, 360) * (1.0 + 0.07 * part)
	# 往他們兩個人中間靠近；掌櫃是往那盞燈。
	var look := Vector2(0.6, 0.5) if is_home else Vector2(0.72, 0.62)
	var box := Rect2((Vector2(640, 360) - size_now) * look, size_now)
	draw_texture_rect(picture, box, false, Color(1, 1, 1, fade))
	if is_home:
		# 門外慢慢亮起來。
		_glow(Vector2(184, 118), 190.0, Color(1.0, 0.74, 0.5, 0.55 * part * fade))


func _draw_last_word() -> void:
	if is_home:
		_band(smoothstep(1.2, 1.8, _time))
		var shown := LAST_WORD.left(floori(maxf(_time - 1.9, 0.0) * 6.0))
		_center(BAND.get_center().y + 7.0, shown, 21, KEEPER_TINT, LAST_WORD)


func _band(fade: float) -> void:
	draw_rect(BAND, Color(DARK, 0.74 * fade))


## 字放在圖的下緣，不蓋到人。
func _draw_card() -> void:
	_draw_art(1.0, (_card + minf(_time / CARD_TIME, 1.0)) / _cards.size())
	var fade := smoothstep(0.1, 0.9, _time) * (1.0 - smoothstep(CARD_TIME, CARD_TIME + 0.7, _time))
	_band(1.0)
	var lines := _cards[_card].split("\n")
	for index: int in lines.size():
		var y := BAND.get_center().y + 6.0 - (lines.size() - 1) * 12.0 + index * 24.0
		_center(y, lines[index], 18, Color(HudArt.TEXT, fade))
	# 最後一張看完，暗下來。
	if _card == _cards.size() - 1:
		draw_rect(Rect2(0, 0, 640, 360), Color(DARK, smoothstep(CARD_TIME, CARD_TIME + 0.7, _time)))


## 置中寫字。慢慢出字的時候照整句的寬度排，字才不會一直移動。
func _center(y: float, text: String, font_size: int, tint: Color, whole := "") -> void:
	var font := ShopView.serif()
	var full := text if whole == "" else whole
	var wide := font.get_string_size(full, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var at := Vector2(320.0 - wide * 0.5, y)
	var edge := Color(DARK, tint.a)
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 5, edge)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, tint)
