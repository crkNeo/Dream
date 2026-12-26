class_name ChoiceView
extends ShopView
## 打倒王之後，決定這個夢的去留。按兩次才算數，不會手滑。

const CARD := Vector2(184, 236)
const TOP := 74.0
## 三個小場景，由上往下，tools/bake/fates.py 烤的。
const SCENES := preload("res://art/ui/fates.png")
const HALO := preload("res://data/ui_halo.tres")
const TITLES: Array[String] = ["清除", "收押", "歸還"]
const TINTS: Array[Color] = [
	Color(0.72, 0.80, 0.92), Color(0.93, 0.36, 0.42), Color(1.0, 0.78, 0.42)
]

var job: Commission
## 有幾張卡。在夢裡已經打下去的，就沒有歸還。
var count := 3
## 一開始哪張都不選，不替玩家決定。
var index := -1
var is_sure := false

var _lift: Array[float] = [0.0, 0.0, 0.0]


func ask(new_job: Commission) -> DreamRecord.Fate:
	job = new_job
	count = 2 if job.verdict == Commission.Verdict.STRUCK else 3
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
		_select(clampi(index + step, 0, count - 1))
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
	for card: int in count:
		if _box(card).grow(4).has_point(point):
			return card
	return -1


func _box(card: int) -> Rect2:
	return Rect2(Vector2(329.0 - count * 101.0 + card * 202.0, TOP - _lift[card] * 8.0), CARD)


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
				gain += "\n%s\n%s" % [_legend_words(false), _price_words(false)]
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
					note += "\n" + _legend_words(false)
				return [place, "技能「%s」\n%s" % [Links.title_of(skill), note], after]
			var gem := Links.find(job.gift)
			return [place, "輔助「%s」\n%s" % [gem.title, gem.brief], after]
	var gift := "%d 個碎屑，種類自己選" % job.returned()
	if job.is_main:
		gift = "%s\n%s" % [_legend_words(true), _price_words(true)]
	return ["把夢交回本人手上。", gift, StoryLines.after(job.client_id, DreamRecord.Fate.RETURNED)]


## 打倒的是撿到的那種，歸還的是他送的那種。
func _legend_words(is_gift: bool) -> String:
	return "%s：%s" % ["送你" if is_gift else "撿到", _legend(is_gift).title]


## 沒有收押的那一招，之後要多少錢。
func _price_words(is_half: bool) -> String:
	var id := Commission.skill_of(job.client_id)
	return "改造台：%s %d 元" % [Links.title_of(id), Lessons.price_of(id, is_half)]


func _legend(is_gift: bool) -> GearBase:
	return Gear.find_legend(Commission.legend_of(job.client_id), is_gift)


func _draw() -> void:
	draw_rect(Rect2(0, 0, 640, 360), Color(0.035, 0.02, 0.055))
	_shine(Vector2(320, 170), 340.0, 0.7)
	# 櫃台的檯面，三張紙並排放著。
	HudArt.panel(self, &"wood", Rect2(-10, 150, 660, 166), Color(0.62, 0.58, 0.64))
	HudArt.say(self, Vector2(320.0 - HudArt.width_of("%s的夢" % job.client, 13) * 0.5, 24),
		"%s的夢" % job.client, HudArt.GOLD, 13)
	write_center(Rect2(0, 50, 640, 20), "要怎麼處理？", 20, HudArt.TEXT, serif())
	for card: int in count:
		var seen := clampf(clock * 2.0 - 0.4 - card * 0.18, 0.0, 1.0)
		_draw_card(card, 1.0 if is_instant else seen)
	var rule := ""
	if job.is_main and index >= 0:
		# 同一件東西有兩種，規則寫在卡片下面，跟著選到的那張換。
		var legend := _legend(index == DreamRecord.Fate.RETURNED)
		rule = "%s：%s" % [legend.title, legend.brief.replace("\n", "")]
	var hint := "%s　選擇　　%s　決定" % [sides_name(), confirm_name()]
	if is_full(index):
		hint = "架子和庫房都滿了，這個夢放不下"
	elif is_sure:
		hint = "真的要「%s」嗎？　再按一次 %s" % [TITLES[index], confirm_name()]
	_foot(rule, hint, HudArt.GOLD if is_sure else HudArt.TEXT)


## 三張紙一樣大、一樣亮，選到的那張才拿起來。
func _draw_card(card: int, fade: float) -> void:
	if fade <= 0.0:
		return
	var box := _box(card)
	box.position.y += roundf((1.0 - fade) * 20.0)
	var tint := TINTS[card]
	draw_rect(Rect2(box.position + Vector2(4, 6), box.size), Color(0, 0, 0, 0.4 * fade))
	var paper := HudArt.SHADED.lerp(Color.WHITE, _lift[card])
	HudArt.panel(self, &"page", box, Color(paper, fade))
	var top := Rect2(box.position + Vector2(9, 9), Vector2(box.size.x - 18.0, 58))
	HudArt.panel(self, &"recess", top, Color(1, 1, 1, fade))
	var light := (0.7 + 0.3 * _lift[card]) * fade
	_draw_scene(card, top.grow(-2.0), light)
	var words := Color(HudArt.PRINT, fade)
	var ink := Color(HudArt.ink_of(tint), fade)
	var line := Rect2(box.position + Vector2(0, 90), Vector2(box.size.x, 20))
	write_center(line, TITLES[card], 20, words, serif())
	var said := texts(card)
	var left := box.position + Vector2(13, 0)
	var line_box := Vector2(box.size.x - 24.0, 20)
	write_wrapped(Rect2(left + Vector2(0, 109), line_box), said[0], 11, words)
	for row: Array in [[128.0, "你得到", said[1]], [194.0, job.client, said[2]]]:
		var at := left + Vector2(0, row[0] as float)
		draw_rect(Rect2(at + Vector2(0, -11), Vector2(line_box.x, 1)), Color(ink, 0.4 * fade))
		write(at + Vector2(0, 1), row[1] as String, 9, ink)
		write_wrapped(Rect2(at + Vector2(0, 14), line_box), row[2] as String, 11, words)
	if _lift[card] > 0.5:
		HudArt.picked(self, box)


## 每張卡上面的小場景。圖是烤好的，會動的是上面的光和粉末。
func _draw_scene(card: int, box: Rect2, light: float) -> void:
	var source := Rect2(Vector2(0, card * box.size.y), box.size)
	draw_texture_rect_region(SCENES, box, source, Color(light, light, light))
	var tint := TINTS[card]
	match card:
		0:
			# 三張的光一樣大、一樣亮，才不會哪張看起來比較好。
			glow(box, Vector2(104, 26), 62.0, Color(tint, light * 0.25))
			# 剩下的粉末從瓶口往上飄，飄到一半就沒有了。
			for index_now: int in 16:
				var age := fposmod(clock * 0.22 + index_now * 0.619, 1.0)
				var sway := sin(clock * 1.3 + index_now * 2.0) * 5.0
				var at := box.position + Vector2(94.0 + index_now * 5 % 34 + sway, 40.0 - age * 40.0)
				var side := 1.0 + index_now % 2
				draw_rect(Rect2(at.floor(), Vector2.ONE * side), Color(tint, light * sin(age * PI) * 0.9))
		1:
			# 罐子裡的光一下強一下弱，像在呼吸。
			var pulse := 0.5 + 0.5 * sin(clock * 2.6)
			glow(box, Vector2(87, 26), 62.0, Color(tint, light * (0.18 + 0.14 * pulse)))
		2:
			glow(box, Vector2(72, 24), 62.0, Color(tint, light * (0.25 + 0.05 * sin(clock * 0.9))))
			for index_now: int in 12:
				var age := fposmod(clock * 0.13 + index_now * 0.619, 1.0)
				var at := box.position + Vector2(66.0 - age * 34.0 + index_now * 7 % 30, 8.0 + age * 42.0)
				draw_rect(Rect2(at.floor(), Vector2.ONE), Color(1.0, 0.95, 0.75, light * sin(age * PI)))


## 一團柔光，不會跑出框外。
func glow(box: Rect2, at: Vector2, size_px: float, tint: Color) -> void:
	var area := Rect2(box.position + at - Vector2.ONE * size_px, Vector2.ONE * size_px * 2.0)
	var seen := area.intersection(box)
	var scale_by := HALO.get_width() / area.size.x
	var source := Rect2((seen.position - area.position) * scale_by, seen.size * scale_by)
	draw_texture_rect_region(HALO, seen, source, tint)
