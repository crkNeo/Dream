class_name UpgradeView
extends ShopView
## 改造台：用錢強化四招基礎技能。由左到右和按鍵的順序一樣。

signal upgraded

const ICONS := preload("res://art/skills/icons.png")
const ICON := 24.0
const CARD := Vector2(142, 176)
const TOP := 98.0
const SKILLS: Array[SkillData] = [
	preload("res://data/skills/ticket.tres"),
	preload("res://data/skills/bell.tres"),
	preload("res://data/skills/stamp.tres"),
]

var index := 0

## 剛升級的那張亮一下。
var _flash := 0.0


func ask() -> void:
	open()
	await closed


func id_of(card: int) -> StringName:
	return Story.LANTERN if card == 0 else SKILLS[card - 1].id


func handle(event: InputEvent) -> bool:
	if clock < 0.35:
		return true
	index = clampi(index + ShopView.step_of(event), 0, SKILLS.size())
	var motion := ShopView.hover_of(event)
	var mouse := event as InputEventMouseButton
	if motion != null and _at(motion.position) >= 0:
		index = _at(motion.position)
	elif ShopView.is_cancel(event):
		close(0)
	elif ShopView.is_confirm(event) and (mouse == null or _at(mouse.position) == index):
		if Story.upgrade(id_of(index)):
			_flash = 1.0
			upgraded.emit()
	return true


func _process(delta: float) -> void:
	super(delta)
	_flash = maxf(_flash - delta * 2.5, 0.0)


func _box(card: int) -> Rect2:
	return Rect2(Vector2(21.0 + card * 152.0, TOP), CARD)


func _at(point: Vector2) -> int:
	for card: int in SKILLS.size() + 1:
		if _box(card).has_point(point):
			return card
	return -1


func _draw() -> void:
	var fade := minf(clock * 2.6, 1.0)
	draw_rect(Rect2(0, 0, 640, 360), Color(0.035, 0.02, 0.055, 0.9 * fade))
	write_center(Rect2(0, 48, 640, 20), "改造台", 20, Color(CREAM, fade), serif())
	write_center(Rect2(0, 72, 640, 20), "手上　%d 元" % Story.money, 13, Color(GOLD, fade))
	for card: int in SKILLS.size() + 1:
		_draw_card(card, fade)
	var level := Story.level_of(id_of(index))
	var lack := Story.UPGRADES.cost(level) - Story.money
	var act := "%s　強化" % confirm_name()
	if level >= Story.UPGRADES.max_level:
		act = "已經滿級"
	elif lack > 0:
		act = "還差 %d 元" % lack
	var hint := "%s　選擇　　%s　　%s　離開" % [sides_name(), act, cancel_name()]
	write_center(Rect2(0, 330, 640, 20), hint, 12, Color(CREAM, fade))


func _draw_card(card: int, fade: float) -> void:
	var rules := Story.UPGRADES
	var id := id_of(card)
	var level := Story.level_of(id)
	var is_full := level >= rules.max_level
	var is_picked := card == index
	var light := (1.0 if is_picked else 0.6) * fade
	var box := _box(card)
	draw_rect(box, Color(0.10, 0.07, 0.13, 0.95 * fade))
	if is_picked:
		draw_rect(box, Color(GOLD, 0.35 * _flash))
	draw_rect(box, Color(GOLD, light), false, 1.0 + float(is_picked))
	var data: SkillData = null if card == 0 else SKILLS[card - 1]
	var icon := Rect2(box.position + Vector2(47, 14), Vector2.ONE * ICON * 2.0)
	var source := Rect2((0 if data == null else data.icon) * ICON, 0, ICON, ICON)
	draw_texture_rect_region(ICONS, icon, source, Color(1, 1, 1, light))
	var ink := Color(CREAM, light)
	var line := Rect2(box.position + Vector2(0, 84), box.size)
	write_center(line, "提燈揮打" if data == null else data.title, 15, ink, serif())
	line.position.y += 22.0
	write_center(line, "%d 級／%d 級" % [level, rules.max_level], 12, ink)
	line.position.y += 24.0
	var now := "傷害 +%d%%" % roundi(rules.power(id, level) * 100.0 - 100.0)
	if not is_full:
		now += " → +%d%%" % roundi(rules.power(id, level + 1) * 100.0 - 100.0)
	write_center(line, now, 12, ink)
	line.position.y += 28.0
	var is_enough := Story.money >= rules.cost(level)
	var price := "滿級" if is_full else "%d 元" % rules.cost(level)
	write_center(line, price, 14, Color(GOLD if is_enough or is_full else CREAM, light))
