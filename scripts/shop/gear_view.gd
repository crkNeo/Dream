class_name GearView
extends ShopView
## 木箱：左邊是身上六格，中間是箱子，右邊是詳細說明。先挑一件，再挑要做什麼。

signal changed

const ICONS := preload("res://art/skills/gear.png")
const CELL := 34.0
const PER_ROW := 6
const SLOTS := 6
const DETAIL := Vector2(424, 52)
## 說明的那張紙多寬。
const DETAIL_WIDE := 213.0
const LINE := 14.0
## 對一件東西能做的事。中間四個是碎屑。
const ACTS: Array[StringName] = [&"wear", &"fear", &"desire", &"repeat", &"wake", &"scrap"]
const ACT_WORDS: Dictionary[StringName, String] = {
	&"fear": "全部重洗", &"desire": "加一條", &"repeat": "重刷數字", &"wake": "拿掉一條",
	&"scrap": "換成碎屑"
}

## 選到第幾格：0 到 5 是身上，之後是箱子。
var index := SLOTS
## 正在挑要做什麼。
var is_acting := false
var act := 0

var _flash := 0.0
var _refusal := ""
## 拆解要按兩次。
var _is_sure := false


func _init() -> void:
	super()
	is_grid = true
	_add_under(_draw_under)


func ask() -> void:
	index = SLOTS if not Story.bag.is_empty() else 0
	is_acting = false
	act = 0
	_say("")
	open()
	await closed


func picked() -> GearItem:
	if index < SLOTS:
		return Story.worn[index]
	return Story.bag[index - SLOTS] if index - SLOTS < Story.bag.size() else null


func handle(event: InputEvent) -> bool:
	if clock < 0.35:
		return true
	var motion := ShopView.hover_of(event)
	var mouse := event as InputEventMouseButton
	var way := ShopView.way_of(event)
	if way != Vector2.ZERO:
		steer(way)
	elif motion != null:
		_hover(motion.position)
	elif ShopView.is_cancel(event):
		_say("")
		if is_acting:
			is_acting = false
		else:
			close(0)
	elif ShopView.is_confirm(event):
		if mouse == null:
			_confirm()
		elif not (mouse.double_click and _is_sure):
			# 滑鼠連點兩下不算按兩次，不然來不及看就拆掉了。
			_click(mouse.position)
	return true


func steer(way: Vector2) -> void:
	_say("")
	if is_acting:
		act = clampi(act + roundi(way.x), 0, ACTS.size() - 1)
	elif index < SLOTS:
		index = clampi(index + roundi(way.y), 0, SLOTS - 1)
		if way.x > 0.5:
			index = SLOTS + mini(index, _rows() - 1) * PER_ROW
	elif way.x < -0.5 and (index - SLOTS) % PER_ROW == 0:
		index = floori((index - SLOTS) / float(PER_ROW))
	else:
		var cell := index - SLOTS
		var column := clampi(cell % PER_ROW + roundi(way.x), 0, PER_ROW - 1)
		var row := floori(cell / float(PER_ROW)) + roundi(way.y)
		index = SLOTS + clampi(row, 0, _rows() - 1) * PER_ROW + column


func _hover(point: Vector2) -> void:
	if is_acting:
		if _act_at(point) >= 0 and _act_at(point) != act:
			act = _act_at(point)
			_say("")
	elif _cell_at(point) >= 0:
		index = _cell_at(point)


func _click(point: Vector2) -> void:
	if _cell_at(point) >= 0:
		index = _cell_at(point)
		is_acting = false
		_say("")
		_confirm()
	elif is_acting and _act_at(point) >= 0:
		if act != _act_at(point):
			act = _act_at(point)
			_say("")
		_confirm()


func _confirm() -> void:
	var item := picked()
	if item == null:
		return
	if not is_acting:
		is_acting = true
		# 不沿用上一件的動作，連按兩下才不會把這件洗掉。
		act = 0
		return
	var is_worn := index < SLOTS
	var kind := ACTS[act]
	var is_sure := _is_sure
	_say("")
	match kind:
		&"wear":
			_refusal = Gear.take_off(index) if is_worn else Gear.wear(index - SLOTS)
		&"scrap":
			if is_worn:
				_refusal = "先拿下來才能拆"
			elif is_sure or item.base.is_legend:
				_refusal = Gear.scrap(index - SLOTS)
			else:
				_is_sure = true
				_refusal = "再按一次就拆掉，拿不回來"
				return
		_:
			_refusal = Gear.craft(kind, item)
	if _refusal != "":
		return
	_flash = 1.0
	# 東西換了位置或不見了，就回去挑下一件。用碎屑可以一直接著用。
	if kind in [&"wear", &"scrap"]:
		is_acting = false
	changed.emit()


func _say(words: String) -> void:
	_refusal = words
	_is_sure = false


func _process(delta: float) -> void:
	super(delta)
	_flash = maxf(_flash - delta * 2.5, 0.0)


func _rows() -> int:
	# 傳奇在箱子滿的時候也收得進來，要看得到。
	return ceili(maxi(Gear.RULES.bag_size, Story.bag.size()) / float(PER_ROW))


func _cell_box(cell: int) -> Rect2:
	if cell < SLOTS:
			return Rect2(18, 52 + cell * 39.0, 160, 36)
	var spot := Vector2((cell - SLOTS) % PER_ROW, floorf((cell - SLOTS) / float(PER_ROW)))
	return Rect2(Vector2(197, 60) + spot * (CELL + 2.0), Vector2.ONE * CELL)


func _act_box(card: int) -> Rect2:
	return Rect2(24 + card * 99.5, 293, 95, 32)


func _cell_at(point: Vector2) -> int:
	for cell: int in SLOTS + _rows() * PER_ROW:
		if _cell_box(cell).has_point(point):
			return cell
	return -1


func _act_at(point: Vector2) -> int:
	for card: int in ACTS.size():
		if _act_box(card).has_point(point):
			return card
	return -1


# ---- 畫 ----


func _draw() -> void:
	_rise()
	for cell: int in SLOTS + _rows() * PER_ROW:
		_draw_cell(cell)
	var item := picked()
	if item != null:
		var low := _draw_item(item, DETAIL, true)
		var slot := Gear.PLACES.find(item.base.place)
		if index >= SLOTS and item.base.place != &"pocket" and Story.worn[slot] != null:
			HudArt.say(self, Vector2(DETAIL.x + 4.0, low + 12.0), "現在裝著", HudArt.DIM, 10)
			_draw_item(Story.worn[slot], Vector2(DETAIL.x, low + 16.0), false)
	for card: int in ACTS.size():
		_draw_act(card, item)
	draw_set_transform(Vector2.ZERO)
	var count := "%d／%d" % [Story.bag.size(), Gear.RULES.bag_size]
	_head("木箱", &"bag", count, "只有傳奇會改變樣子。")
	_foot("", _hint(), HudArt.TEXT if _refusal == "" else HudArt.GOLD)


## 打開的木箱：裡面一格一格，正面有鑰匙孔。箱子裝太滿，正面就讓給格子。
func _draw_under(on: Control) -> void:
	_dusk(0.92, Vector2(304, 130), on)
	_rise(on)
	var inside := Rect2(193, 56, PER_ROW * 36.0 + 6.0, _rows() * 36.0 + 6.0)
	if inside.end.y < 220.0:
		var front := Rect2(179, inside.end.y - 6.0, 250, 294.0 - inside.end.y)
		WoodFrame.draw(on, front, false)
		WoodFrame.plate(on, front.get_center() + Vector2(0, 4), 0.42)
	WoodFrame.draw(on, inside.grow(14.0), false)
	_shine(inside.get_center(), 130.0, 0.5, on)


func _draw_cell(cell: int) -> void:
	var box := _cell_box(cell)
	var item: GearItem = null
	if cell < SLOTS:
		item = Story.worn[cell]
	elif cell - SLOTS < Story.bag.size():
		item = Story.bag[cell - SLOTS]
	var is_picked := cell == index
	if cell < SLOTS:
		HudArt.button(self, box, is_picked, 1.0, _flash)
	else:
		HudArt.panel(self, &"recess", box)
	var at := box.position + (Vector2(8, 6) if cell < SLOTS else Vector2(5, 5))
	var frame := Rect2(at - Vector2(3, 3), Vector2(30, 30))
	if item != null:
		draw_rect(frame.grow(-2.0), Color(item.tint(), 0.2))
		var source := Rect2(item.base.icon * 24.0, 0, 24, 24)
		draw_texture_rect_region(ICONS, Rect2(at, Vector2(24, 24)), source)
		# 幾條詞綴看框的顏色，沒選到也分得出來。
		draw_rect(frame.grow(-0.5), Color(item.tint(), 0.85), false, 1.0)
	if cell < SLOTS:
		if item == null:
			draw_rect(frame.grow(-0.5), Color(HudArt.BRASS, 0.35), false, 1.0)
		write(at + Vector2(34, 8), Gear.PLACE_NAMES[cell], 9, HudArt.DIM)
		var tint := HudArt.DIM if item == null else item.tint()
		write(at + Vector2(34, 23), "空的" if item == null else item.base.title, 12, tint)
	elif is_picked:
		draw_rect(box, Color(GOLD, 0.4 * _flash))
		HudArt.picked(self, box.grow(-1.0))


## 畫一件東西的說明，像綁在上面的吊牌。寫不下就換行，回傳畫到哪裡。
func _draw_item(item: GearItem, at: Vector2, is_main: bool) -> float:
	var wide := DETAIL_WIDE - 14.0
	var font := ThemeDB.fallback_font
	var left := HORIZONTAL_ALIGNMENT_LEFT
	var lines := words_of(item)
	var talls: Array[float] = []
	var tall := 32.0
	for line: String in lines:
		var used := font.get_multiline_string_size(line, left, wide, 10, -1, HudArt.BREAKS).y
		talls.append(LINE * maxf(1.0, roundf(used / font.get_height(10))))
		tall += talls.back()
	var box := Rect2(at, Vector2(DETAIL_WIDE, tall))
	draw_rect(Rect2(at + Vector2(3, 4), box.size), Color(0, 0, 0, 0.35))
	HudArt.panel(self, &"page", box, Color.WHITE if is_main else HudArt.SHADED)
	var ink := HudArt.ink_of(item.tint())
	var title := "%s　%s" % [item.base.title, GearItem.NAMES[item.rarity()]]
	if item.base.is_legend:
		title += "・送的" if item.base.is_gift else "・撿到的"
	write(at + Vector2(8, 18), title, 12, ink, serif())
	draw_rect(Rect2(at + Vector2(8, 22), Vector2(wide, 1)), Color(ink, 0.5))
	var top := 34.0
	for row: int in lines.size():
		var tint := HudArt.PRINT if row > 0 else Color(HudArt.PRINT, 0.75)
		write_wrapped(Rect2(at + Vector2(8, top), Vector2(wide, 0)), lines[row], 10, tint)
		top += talls[row]
	return box.end.y


## 第一行是本身就有的，之後一條詞綴一行，括號裡是刷得到的範圍。
static func words_of(item: GearItem) -> Array[String]:
	if item.base.is_legend:
		var said: Array[String] = []
		said.assign(item.base.brief.split("\n"))
		for record: DreamRecord in Story.records:
			if Commission.legend_of(record.client_id) == item.base.pair and record.fought > 0:
				var words := "第 %d 晚，你和牠打了 %d 秒。" % [record.night, record.fought]
				if record.client_id == StoryLines.INES:
					# 這雙鞋記得的不是你打了多久，是牠擋了多久。
					words = "擋住他　%.1f 秒" % Story.held
				said.append(words)
		return said + (["傳奇不能用碎屑改。"] as Array[String])
	var lines: Array[String] = []
	for stat: StringName in item.base.stats:
		lines.append("本身　" + Gear.find_affix(stat).word(item.base.stats[stat]))
	for affix: GearItem.Affix in item.affixes:
		var line := affix.word()
		if affix.data.can_vary(affix.tier):
			line += "（%s）" % affix.data.span(affix.tier)
		lines.append("%d 階　%s" % [affix.tier, line])
	return lines


func _draw_act(card: int, item: GearItem) -> void:
	var kind := ACTS[card]
	var box := _act_box(card)
	var is_shard := kind in Gear.SHARDS
	var is_off := item == null or (is_shard and Gear.refusal(kind, item) != "")
	var is_picked := is_acting and card == act
	var light := 0.45 if is_off else 1.0
	HudArt.button(self, box, is_picked, light)
	var title := "拆解"
	var below: String = ACT_WORDS.get(kind, "")
	var tint := HudArt.TEXT
	if kind == &"wear":
		title = "拿下來" if index < SLOTS else "裝上"
		below = "放回木箱" if index < SLOTS else "穿到身上"
	elif is_shard:
		title = "%s碎屑 %d" % [Gear.SHARD_NAMES[kind], Story.bits.get(kind, 0)]
		tint = Gear.SHARD_TINTS[kind]
	write_center(Rect2(box.position + Vector2(0, 14), box.size), title, 11, Color(tint, light))
	var ink := Color(HudArt.TEXT, light * 0.8)
	write_center(Rect2(box.position + Vector2(0, 26), box.size), below, 9, ink)


func _hint() -> String:
	if _refusal != "":
		return _refusal
	var move := "左搖桿" if InputSetup.using_pad else ("A／D" if is_acting else "WASD")
	var words := "%s　選擇　　" % move
	if picked() != null:
		words += "%s　%s　　" % [confirm_name(), "確定" if is_acting else "選這件"]
	return words + "%s　%s" % [cancel_name(), "換一件" if is_acting else "離開"]
