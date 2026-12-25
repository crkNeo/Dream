class_name GearView
extends ShopView
## 木箱：左邊是身上六格，中間是箱子，右邊是詳細說明。先挑一件，再挑要做什麼。

signal changed

const ICONS := preload("res://art/skills/gear.png")
const CELL := 34.0
const PER_ROW := 6
const SLOTS := 6
const DETAIL := Vector2(424, 54)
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
		return Rect2(24, 54 + cell * 39.0, 160, 35)
	var spot := Vector2((cell - SLOTS) % PER_ROW, floorf((cell - SLOTS) / float(PER_ROW)))
	return Rect2(Vector2(200, 54) + spot * (CELL + 2.0), Vector2.ONE * CELL)


func _act_box(card: int) -> Rect2:
	return Rect2(24 + card * 99.5, 292, 95, 32)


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
	var fade := minf(clock * 2.6, 1.0)
	draw_rect(Rect2(0, 0, 640, 360), Color(0.035, 0.02, 0.055, 0.94 * fade))
	write(Vector2(24, 38), "木箱", 20, Color(CREAM, fade), serif())
	var rule := "%d／%d 件。只有傳奇會改變樣子。" % [Story.bag.size(), Gear.RULES.bag_size]
	write(Vector2(76, 38), rule, 11, Color(CREAM, 0.7 * fade))
	for cell: int in SLOTS + _rows() * PER_ROW:
		_draw_cell(cell, fade)
	var item := picked()
	if item != null:
		var low := _draw_item(item, DETAIL, fade)
		var slot := Gear.PLACES.find(item.base.place)
		if index >= SLOTS and item.base.place != &"pocket" and Story.worn[slot] != null:
			write(Vector2(DETAIL.x, low + 10), "現在裝著", 9, Color(CREAM, 0.6 * fade))
			_draw_item(Story.worn[slot], Vector2(DETAIL.x, low + 14), fade * 0.75)
	for card: int in ACTS.size():
		_draw_act(card, item, fade)
	_draw_hint(fade)


func _draw_cell(cell: int, fade: float) -> void:
	var box := _cell_box(cell)
	var item: GearItem = null
	if cell < SLOTS:
		item = Story.worn[cell]
	elif cell - SLOTS < Story.bag.size():
		item = Story.bag[cell - SLOTS]
	var is_picked := cell == index
	draw_rect(box, Color(0.10, 0.07, 0.13, 0.95 * fade))
	if is_picked:
		draw_rect(box, Color(GOLD, 0.4 * _flash))
	var at := box.position + Vector2(5, 5)
	if item != null:
		draw_rect(box, Color(item.tint(), 0.14 * fade))
		var source := Rect2(item.base.icon * 24.0, 0, 24, 24)
		draw_texture_rect_region(ICONS, Rect2(at, Vector2(24, 24)), source, Color(1, 1, 1, fade))
	if cell < SLOTS:
		write(at + Vector2(32, 9), Gear.PLACE_NAMES[cell], 9, Color(CREAM, 0.6 * fade))
		var tint := Color(CREAM, 0.35) if item == null else item.tint()
		var title := "空的" if item == null else item.base.title
		write(at + Vector2(32, 23), title, 12, Color(tint, tint.a * fade))
	var edge := Color(CREAM, 0.12) if item == null else Color(item.tint(), 0.6)
	if is_picked:
		edge = GOLD
	draw_rect(box, Color(edge, edge.a * fade), false, 2.0 if is_picked else 1.0)


## 畫一件東西的說明，回傳畫到哪裡。
func _draw_item(item: GearItem, at: Vector2, fade: float) -> float:
	var lines := words_of(item)
	var tall := 24.0 + lines.size() * LINE
	var box := Rect2(at, Vector2(208, tall))
	draw_rect(box, Color(0.10, 0.07, 0.13, 0.95 * fade))
	draw_rect(box, Color(item.tint(), 0.6 * fade), false, 1.0)
	var title := "%s　%s" % [item.base.title, GearItem.NAMES[item.rarity()]]
	write(at + Vector2(7, 15), title, 12, Color(item.tint(), fade), serif())
	for row: int in lines.size():
		var tint := CREAM if row > 0 else DIM
		write(at + Vector2(7, 30 + row * LINE), lines[row], 10, Color(tint, fade))
	return box.end.y


## 第一行是本身就有的，之後一條詞綴一行，括號裡是刷得到的範圍。
static func words_of(item: GearItem) -> Array[String]:
	if item.base.is_legend:
		return [item.base.brief, "傳奇不能用碎屑改。"]
	var lines: Array[String] = []
	for stat: StringName in item.base.stats:
		lines.append("本身　" + Gear.find_affix(stat).word(item.base.stats[stat]))
	for affix: GearItem.Affix in item.affixes:
		var line := affix.word()
		if affix.data.can_vary(affix.tier):
			line += "（%s）" % affix.data.span(affix.tier)
		lines.append("%d 階　%s" % [affix.tier, line])
	return lines


func _draw_act(card: int, item: GearItem, fade: float) -> void:
	var kind := ACTS[card]
	var box := _act_box(card)
	var is_shard := kind in Gear.SHARDS
	var is_off := item == null or (is_shard and Gear.refusal(kind, item) != "")
	var is_picked := is_acting and card == act
	var light := (0.4 if is_off else 1.0 if is_picked else 0.75) * fade
	draw_rect(box, Color(0.10, 0.07, 0.13, 0.95 * fade))
	draw_rect(box, Color(GOLD if is_picked else CREAM, light if is_picked else light * 0.35), false,
		2.0 if is_picked else 1.0)
	var title := "拆解"
	var below: String = ACT_WORDS.get(kind, "")
	var tint := CREAM
	if kind == &"wear":
		title = "拿下來" if index < SLOTS else "裝上"
		below = "放回木箱" if index < SLOTS else "穿到身上"
	elif is_shard:
		title = "%s碎屑 %d" % [Gear.SHARD_NAMES[kind], Story.bits.get(kind, 0)]
		tint = Gear.SHARD_TINTS[kind]
	write_center(Rect2(box.position + Vector2(0, 14), box.size), title, 11, Color(tint, light))
	var ink := Color(CREAM, light * 0.8)
	write_center(Rect2(box.position + Vector2(0, 27), box.size), below, 9, ink)


func _draw_hint(fade: float) -> void:
	var move := "左搖桿" if InputSetup.using_pad else ("A／D" if is_acting else "WASD")
	var words := "%s　選擇　　" % move
	if picked() != null:
		words += "%s　%s　　" % [confirm_name(), "確定" if is_acting else "選這件"]
	words += "%s　%s" % [cancel_name(), "換一件" if is_acting else "離開"]
	if _refusal != "":
		words = _refusal
	write_center(Rect2(0, 346, 640, 20), words, 12, Color(GOLD, fade))
