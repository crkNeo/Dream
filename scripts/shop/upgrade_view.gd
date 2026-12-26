class_name UpgradeView
extends ShopView
## 改造台：木頭工作台上攤著一張張工單。上排用錢強化四招基礎技能，下排用錢學會錯過的技能。

signal upgraded

const ICONS := preload("res://art/skills/icons.png")
const ICON := 24.0
const CARD := Vector2(142, 134)
const TOP := 60.0
const LOW := Vector2(96, 78)
const LOW_TOP := 216.0
## 整張工作台。
const BENCH := Rect2(8, 50, 624, 256)
## 還沒有第二排的時候，檯面只到這麼高，往下移到中間。
const SHORT := 156.0
const SHORT_DOWN := 46.0
const SKILLS: Array[SkillData] = [
	preload("res://data/skills/ticket.tres"),
	preload("res://data/skills/bell.tres"),
	preload("res://data/skills/stamp.tres"),
]

## 選到哪一張，上排排完接著下排。
var index := 0
## 下排：遇過的技能。
var lessons: Array[StringName] = []

## 剛升級的那張亮一下。
var _flash := 0.0


func _init() -> void:
	super()
	is_grid = true
	_add_under(_draw_under)


func ask() -> void:
	lessons = Lessons.known()
	index = mini(index, _count() - 1)
	open()
	await closed


func id_of(card: int) -> StringName:
	if card > SKILLS.size():
		return lessons[card - SKILLS.size() - 1]
	return Story.LANTERN if card == 0 else SKILLS[card - 1].id


func handle(event: InputEvent) -> bool:
	if clock < 0.35:
		return true
	steer(ShopView.way_of(event))
	var motion := ShopView.hover_of(event)
	var mouse := event as InputEventMouseButton
	if motion != null and _at(motion.position) >= 0:
		index = _at(motion.position)
	elif ShopView.is_cancel(event):
		close(0)
	elif ShopView.is_confirm(event) and (mouse == null or _at(mouse.position) == index):
		if Lessons.learn(id_of(index)) if _is_lesson(index) else Story.upgrade(id_of(index)):
			_flash = 1.0
			upgraded.emit()
	return true


## 左右在同一排走，上下換排，換到最靠近的那一張。
func steer(way: Vector2) -> void:
	var is_low := _is_lesson(index)
	if absf(way.x) > absf(way.y):
		var next := index + int(signf(way.x))
		if next >= 0 and next < _count() and _is_lesson(next) == is_low:
			index = next
	elif way.y != 0.0 and (way.y > 0.0) != is_low:
		var from := _box(index).get_center().x
		var best := index
		for card: int in _count():
			if _is_lesson(card) == is_low:
				continue
			var gap := absf(_box(card).get_center().x - from)
			if best == index or gap < absf(_box(best).get_center().x - from):
				best = card
		index = best


func _process(delta: float) -> void:
	super(delta)
	_flash = maxf(_flash - delta * 2.5, 0.0)


func _count() -> int:
	return SKILLS.size() + 1 + lessons.size()


func _is_lesson(card: int) -> bool:
	return card > SKILLS.size()


func _box(card: int) -> Rect2:
	if not _is_lesson(card):
		return Rect2(Vector2(21.0 + card * 152.0, TOP + _down()), CARD)
	# 招式變多就縮窄一點，一排放得下。
	var step := minf(LOW.x + 6.0, 598.0 / lessons.size())
	var spot := Vector2(21.0 + (card - SKILLS.size() - 1) * step, LOW_TOP)
	return Rect2(spot, Vector2(step - 6.0, LOW.y))


func _down() -> float:
	return SHORT_DOWN if lessons.is_empty() else 0.0


func _at(point: Vector2) -> int:
	for card: int in _count():
		if _box(card).has_point(point):
			return card
	return -1


func _draw_under(on: Control) -> void:
	_dusk(0.9, Vector2(320, 110), on)
	_rise(on)
	var bench := BENCH
	if lessons.is_empty():
		bench = Rect2(BENCH.position + Vector2(0, SHORT_DOWN), Vector2(BENCH.size.x, SHORT))
	WoodFrame.draw(on, bench.grow_individual(7, 9, 7, 9))
	_shine(Vector2(320, 120.0 + _down()), 250.0, 0.35, on)


func _draw() -> void:
	_rise()
	for card: int in SKILLS.size() + 1:
		_draw_card(card)
	if not lessons.is_empty():
		HudArt.say(self, Vector2(22, 210), "遇過的招式　學會就一直都會，不佔架子")
	for card: int in range(SKILLS.size() + 1, _count()):
		_draw_lesson(card)
	draw_set_transform(Vector2.ZERO)
	_head("改造台", &"coin", str(Story.money))
	_foot(words(), "%s　選擇　　%s　　%s　離開" % [_ways(), _act(), cancel_name()])


func _ways() -> String:
	if lessons.is_empty():
		return sides_name()
	return "左搖桿" if InputSetup.using_pad else "WASD"


## 按下去會做什麼，不能按就寫原因。
func _act() -> String:
	var id := id_of(index)
	var level := Story.level_of(id)
	var price := Story.UPGRADES.cost(level)
	var act := "強化"
	if _is_lesson(index):
		if Lessons.state_of(id) != "":
			return "不用再學"
		price = Lessons.price_of(id, Lessons.is_half(id))
		act = "學會"
	elif level >= Story.UPGRADES.max_level:
		return "已經滿級"
	if price > Story.money:
		return "還差 %d 元" % (price - Story.money)
	return "%s　%s" % [confirm_name(), act]


## 選到的那一招做什麼。半價的寫出是誰還記得。
func words() -> String:
	var id := id_of(index)
	var data := Links.skill_of(id)
	if data == null:
		return "左鍵的三段揮打，會自動找身邊的敵人。"
	if _is_lesson(index) and Lessons.state_of(id) == "" and Lessons.is_half(id):
		for who: StringName in Commission.MAINS:
			if Commission.skill_of(who) == id:
				return "%s　%s還記得，半價。" % [data.summary, Commission.PLANS[who][0]]
	return data.summary


## 一張工單。選到的抬高一點、亮起來，回傳紙現在在哪裡。
func _draw_sheet(card: int) -> Rect2:
	var box := _box(card)
	var is_picked := card == index
	if is_picked:
		box.position.y -= 3.0
	draw_rect(Rect2(box.position + Vector2(3, 4), box.size), Color(0, 0, 0, 0.35))
	HudArt.panel(self, &"page", box, Color.WHITE if is_picked else HudArt.SHADED)
	if is_picked:
		draw_rect(box.grow(-2.0), Color(GOLD, 0.5 * _flash))
		HudArt.picked(self, box)
	return box


func _draw_icon(at: Vector2, size_px: float, data: SkillData) -> void:
	var box := Rect2(at, Vector2.ONE * size_px)
	var source := Rect2((0 if data == null else data.icon) * ICON, 0, ICON, ICON)
	draw_texture_rect_region(ICONS, box, source)
	HudArt.panel(self, &"slot", box.grow(3.0))


## 價錢寫在一枚硬幣旁邊，錢不夠就淡掉。
func _draw_price(line: Rect2, price: int, font_size: int) -> void:
	var wide := HudArt.width_of(str(price), font_size) + 15.0
	var left := roundf(line.position.x + (line.size.x - wide) * 0.5)
	var light := 1.0 if Story.money >= price else 0.5
	HudArt.put(self, &"coin", Vector2(left, line.position.y - 11.0), Color(1, 1, 1, light))
	write(Vector2(left + 15.0, line.position.y), str(price), font_size, Color(HudArt.PRINT, light))


func _draw_lesson(card: int) -> void:
	var id := id_of(card)
	var data := Links.skill_of(id)
	var state := Lessons.state_of(id)
	var box := _draw_sheet(card)
	# 紙太窄，名字就分兩行。
	var is_narrow := HudArt.width_of(data.title) > box.size.x - 12.0
	var middle := box.position.x + box.size.x * 0.5
	var down := 8.0 if is_narrow else 10.0
	_draw_icon(Vector2(roundf(middle) - 12.0, box.position.y + down), ICON, data)
	var line := Rect2(box.position + Vector2(0, 46 if is_narrow else 53), box.size)
	if is_narrow:
		var half := ceili(data.title.length() / 2.0)
		write_center(line, data.title.left(half), 12, HudArt.PRINT, serif())
		line.position.y += 12.0
		write_center(line, data.title.substr(half), 12, HudArt.PRINT, serif())
	else:
		write_center(line, data.title, 12, HudArt.PRINT, serif())
	line.position.y = box.position.y + 70.0
	if state == "":
		_draw_price(line, Lessons.price_of(id, Lessons.is_half(id)), 12)
	else:
		write_center(line, state, 12, HudArt.PRINT_BLUE)


func _draw_card(card: int) -> void:
	var rules := Story.UPGRADES
	var id := id_of(card)
	var level := Story.level_of(id)
	var is_full := level >= rules.max_level
	var box := _draw_sheet(card)
	var data: SkillData = null if card == 0 else SKILLS[card - 1]
	_draw_icon(box.position + Vector2(47, 11), ICON * 2.0, data)
	var line := Rect2(box.position + Vector2(0, 78), box.size)
	write_center(line, "提燈揮打" if data == null else data.title, 15, HudArt.PRINT, serif())
	line.position.y += 16.0
	write_center(line, "%d 級／%d 級" % [level, rules.max_level], 12, Color(HudArt.PRINT, 0.8))
	line.position.y += 15.0
	var now := "傷害 +%d%%" % roundi(rules.power(id, level) * 100.0 - 100.0)
	if not is_full:
		now += " → +%d%%" % roundi(rules.power(id, level + 1) * 100.0 - 100.0)
	write_center(line, now, 12, HudArt.PRINT)
	line.position.y += 17.0
	if is_full:
		write_center(line, "滿級", 14, HudArt.PRINT_BLUE)
	else:
		_draw_price(line, rules.cost(level), 14)
