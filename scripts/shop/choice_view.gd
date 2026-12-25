class_name ChoiceView
extends ShopView
## 打倒王之後，決定這個夢的去留。按兩次才算數，不會手滑。

const CARD := Vector2(184, 236)
const TOP := 84.0
const TITLES: Array[String] = ["清除", "收押", "歸還"]
const TINTS: Array[Color] = [
	Color(0.72, 0.80, 0.92), Color(0.93, 0.36, 0.42), Color(1.0, 0.78, 0.42)
]

var job: Commission
## 一開始哪張都不選，不替玩家決定。
var index := -1
var is_sure := false

var _lift: Array[float] = [0.0, 0.0, 0.0]


func ask(new_job: Commission) -> DreamRecord.Fate:
	job = new_job
	index = -1
	is_sure = false
	open()
	var picked: int = await closed
	return picked as DreamRecord.Fate


func handle(event: InputEvent) -> bool:
	if clock < 0.8:
		return true
	var motion := ShopView.hover_of(event)
	if motion != null:
		var under := _card_at(motion.position)
		if under >= 0 and under != index:
			_select(under)
		return true
	var step := ShopView.step_of(event)
	if step != 0:
		_select(clampi(index + step, 0, 2))
	elif ShopView.is_cancel(event):
		is_sure = false
	elif ShopView.is_confirm(event) and index >= 0:
		var mouse := event as InputEventMouseButton
		# 滑鼠連點兩下不算按兩次。
		if mouse != null and (mouse.double_click or _card_at(mouse.position) != index):
			return true
		if is_full(index):
			return true
		if is_sure:
			close(index)
		else:
			is_sure = true
	return true


## 架子和庫房都滿了，就不能再收押。
func is_full(card: int) -> bool:
	return card == DreamRecord.Fate.KEPT and Shelf.is_full()


func _select(next: int) -> void:
	if next != index:
		index = next
		is_sure = false


func _card_at(point: Vector2) -> int:
	for card: int in 3:
		if _box(card).grow(4).has_point(point):
			return card
	return -1


func _box(card: int) -> Rect2:
	return Rect2(Vector2(26.0 + card * 202.0, TOP - _lift[card] * 8.0), CARD)


func _process(delta: float) -> void:
	super(delta)
	for card: int in 3:
		_lift[card] = move_toward(_lift[card], 1.0 if card == index else 0.0, delta * 7.0)


## 每張卡：這個夢會怎樣、我得到什麼、她會怎樣。只說發生什麼，不說好不好。
func texts(card: int) -> Array[String]:
	match card:
		0:
			var most := Story.talents.gain(job.is_main, DreamRecord.Fate.CLEARED)
			var usual := Story.talents.gain(job.is_main, DreamRecord.Fate.KEPT)
			var extra := "、多 1 點天賦" if most > usual else ""
			var gain := "%d 元%s" % [job.pay(), extra]
			if job.is_main:
				gain += "\n%s留在鋪子，以後能拿" % Commission.thing_of(job.client_id)
			return ["夢不見了，連同它的來由。", gain, StoryLines.after(job.client_id, DreamRecord.Fate.CLEARED)]
		1:
			var is_regular := job.client_id in Commission.REGULARS
			var place := "放上架子，先保管著。"
			if Story.kept().size() >= Story.SHELF_SIZE:
				place = "架子滿了，先收進庫房。"
			var after := "不會再夢到。滿三晚，就變不回來了。" if is_regular else "不會再夢到。"
			var skill := Links.taught(job.client_id, job.gift)
			if skill != &"":
				var note := "放在架上才會用"
				if is_regular:
					note = "滿三晚變成「%s」" % Links.skill_of(skill).brand_title
				if job.is_main:
					note += "\n%s留在鋪子，以後能拿" % Commission.thing_of(job.client_id)
				return [place, "技能「%s」\n%s" % [Links.title_of(skill), note], after]
			var gem := Links.find(job.gift)
			return [place, "輔助「%s」\n%s" % [gem.title, gem.brief], after]
	var gift := "%d 個碎屑，種類自己選" % job.returned()
	if job.is_main:
		var legend := Gear.find_base(Commission.legend_of(job.client_id))
		gift = "%s：%s" % [legend.title, legend.brief]
	return ["把夢交回本人手上。", gift, StoryLines.after(job.client_id, DreamRecord.Fate.RETURNED)]


func _draw() -> void:
	draw_rect(Rect2(0, 0, 640, 360), Color(0.035, 0.02, 0.055))
	var fade := clampf(clock * 1.6, 0.0, 1.0)
	for ring: int in 5:
		var size := 60.0 + ring * 58.0 + fmod(clock * 9.0, 58.0)
		draw_arc(Vector2(320, 200), size, 0.0, TAU, 80, Color(0.5, 0.3, 0.7, 0.10 * fade), 1.0, true)
	write_center(Rect2(0, 38, 640, 20), "%s的夢" % job.client, 13, Color(GOLD, fade))
	write_center(Rect2(0, 64, 640, 20), "要怎麼處理？", 20, Color(CREAM, fade), serif())
	for card: int in 3:
		_draw_card(card, clampf(clock * 2.0 - 0.4 - card * 0.18, 0.0, 1.0))
	var hint := "%s　選擇　　%s　決定" % [sides_name(), confirm_name()]
	if is_full(index):
		hint = "架子和庫房都滿了，這個夢放不下"
	elif is_sure:
		hint = "真的要「%s」嗎？　再按一次 %s" % [TITLES[index], confirm_name()]
	write_center(Rect2(0, 340, 640, 20), hint, 12, GOLD if is_sure else Color(DIM, 0.7 * fade))


func _draw_card(card: int, fade: float) -> void:
	var box := _box(card)
	box.position.y += (1.0 - fade) * 20.0
	var tint := TINTS[card]
	var light := 0.55 + 0.45 * _lift[card]
	draw_rect(box, Color(0.10, 0.07, 0.13, 0.95 * fade))
	var top := Rect2(box.position, Vector2(box.size.x, 84))
	shade(top, Color(tint, 0.26 * light * fade), Color(tint, 0.0))
	draw_rect(box, Color(tint, (0.25 + 0.65 * _lift[card]) * fade), false, 1.0 + _lift[card])
	var center := box.position + Vector2(box.size.x * 0.5, 40)
	match card:
		0:
			_draw_clear(center, Color(tint, light * fade))
		1:
			_draw_jar(center, Color(tint, light * fade))
		2:
			_draw_open_door(center, Color(tint, light * fade))
	var line := Rect2(box.position + Vector2(0, 90), Vector2(box.size.x, 20))
	write_center(line, TITLES[card], 20, Color(CREAM, light * fade), serif())
	var said := texts(card)
	var left := box.position + Vector2(14, 0)
	var line_box := Vector2(box.size.x - 26.0, 20)
	var words := Color(CREAM, light * fade)
	write_wrapped(Rect2(left + Vector2(0, 114), line_box), said[0], 11, words)
	write(left + Vector2(0, 136), "你得到", 9, Color(tint, light * fade))
	write_wrapped(Rect2(left + Vector2(0, 150), line_box), said[1], 11, words)
	write(left + Vector2(0, 198), "%s　" % job.client, 9, Color(tint, light * fade))
	write_wrapped(Rect2(left + Vector2(0, 212), line_box), said[2], 11, words)


func _draw_clear(at: Vector2, color: Color) -> void:
	for index_now: int in 14:
		var way := Vector2.from_angle(index_now * TAU / 14.0 + clock * 0.2)
		var far := 14.0 + 10.0 * fposmod(clock * 0.5 + index_now * 0.37, 1.0)
		draw_circle(at + way * far, 1.6, Color(color, color.a * (1.0 - (far - 14.0) / 10.0)))
	draw_arc(at, 12.0, 0.0, TAU, 32, Color(color, color.a * 0.5), 1.0, true)


func _draw_jar(at: Vector2, color: Color) -> void:
	var pulse := 0.6 + 0.4 * sin(clock * 2.6)
	draw_circle(at + Vector2(0, 5), 13.0, Color(color, color.a * 0.18 * pulse))
	draw_circle(at + Vector2(0, 5), 7.0, Color(color, color.a * (0.45 + 0.4 * pulse)))
	draw_rect(Rect2(at + Vector2(-13, -10), Vector2(26, 30)), color, false, 1.4)
	draw_rect(Rect2(at + Vector2(-10, -16), Vector2(20, 5)), color)


func _draw_open_door(at: Vector2, color: Color) -> void:
	draw_rect(Rect2(at + Vector2(-13, -18), Vector2(26, 38)), color, false, 1.4)
	var gap := Rect2(at + Vector2(-11, -16), Vector2(22, 36))
	shade(gap, Color(color, color.a * 0.75), Color(color, color.a * 0.25))
	var leaf := PackedVector2Array([
		Vector2(13, -18), Vector2(25, -12), Vector2(25, 26), Vector2(13, 20)
	])
	for corner: int in leaf.size():
		leaf[corner] += at
	draw_colored_polygon(leaf, Color(0.16, 0.10, 0.12, color.a))
	leaf.append(leaf[0])
	draw_polyline(leaf, color, 1.2, true)
