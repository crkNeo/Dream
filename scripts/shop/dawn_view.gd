class_name DawnView
extends ShopView
## 結算。主線單做完就天亮。

const FATES: Array[String] = ["清除", "收押", "歸還"]
## 天賦點加了多少的那塊牌子，靠左下。
const GAIN := Rect2(12, 248, 344, 80)
## 晨光從窗戶斜斜照進來：窗上緣、窗下緣、地上遠的一邊、地上近的一邊。
const SUNBEAM: Array[Vector2] = [
	Vector2(295, 38), Vector2(335, 98), Vector2(236, 352), Vector2(40, 268)
]

var rows: Array[Array] = []
var title := ""
## 這次拿到幾點天賦，和總共拿過幾點。
var points := 0
var total := 0
## 蓋在單子上的章：這個夢怎麼處理的。
var fate := ""

var _hero_at := Vector2.ZERO


func show_result(record: DreamRecord, hero_at := Vector2.ZERO) -> void:
	_hero_at = hero_at
	points = record.points
	total = Story.talent_points + Story.talents.taken.size()
	title = "天亮了" if record.is_main else "結算"
	fate = FATES[record.fate]
	if record.client_id == LateLines.MARA and record.fate == DreamRecord.Fate.KEPT:
		fate = "沒還"
	rows = [["%s的夢" % record.client, fate]]
	match record.fate:
		DreamRecord.Fate.CLEARED:
			rows.append(["拿到", "%d 元" % record.earned])
		DreamRecord.Fate.KEPT:
			var room := ["架子", Story.kept().size(), Story.SHELF_SIZE]
			if record.stored:
				room = ["庫房", Shelf.stored().size(), Shelf.ROOM]
			if record.client_id not in LateLines.NO_CHOICE:
				rows.append([room[0], "%d／%d 格" % [room[1], room[2]]])
			var skill := Links.taught(record.client_id, record.gift)
			if skill != &"":
				rows.append(["學會", Links.title_of(skill)])
				rows.append(["按鍵", "先放上架子" if record.stored else "到架子上裝"])
			if record.client_id in Commission.REGULARS:
				rows.append(["烙印", "還有 %d 晚" % Shelf.BRAND])
		DreamRecord.Fate.RETURNED:
			if not record.is_main:
				var kind: String = Gear.SHARD_NAMES.get(record.picked, "")
				rows.append(["拿到", "%d 個%s碎屑" % [record.earned, kind]])
	if record.is_main:
		_add_legend(record)
		var skill := Commission.skill_of(record.client_id)
		if skill in Lessons.missing():
			var price := Lessons.price_of(skill, Lessons.is_half(skill))
			rows.append(["改造台", "%s　%d 元" % [Links.title_of(skill), price]])
	if record.opened > 0:
		rows.append(["委託牆", "有第 %d 階的單子了" % record.opened])
	if points == 0 and Story.talent_points > 0:
		rows.append(["天賦點", "%d 點可以用" % Story.talent_points])
	if not Story.bag.is_empty():
		rows.append(["木箱", "%d／%d 件" % [Story.bag.size(), Gear.RULES.bag_size]])
	rows.append(["手上", "%d 元　%d 碎屑" % [Story.money, Story.shards]])
	if record.is_main:
		rows.append(["電話", "響了 %d 聲，沒有人接" % StoryLines.RINGS])
	open()
	if is_instant:
		close(0)
	else:
		await closed


## 名字和放在哪裡分兩行，長的名字才不會超出紙。
func _add_legend(record: DreamRecord) -> void:
	var is_gift := record.fate == DreamRecord.Fate.RETURNED
	var legend := Gear.find_legend(Commission.legend_of(record.client_id), is_gift)
	if legend == null:
		return
	var is_worn := Story.worn.any(
		func(item: GearItem) -> bool: return item != null and item.base == legend
	)
	rows.append(["收到" if is_gift else "撿到", legend.title])
	for line: String in legend.brief.split("\n"):
		rows.append(["", line])
	rows.append(["放在", "身上，已經換好了" if is_worn else "木箱"])


func handle(event: InputEvent) -> bool:
	if ShopView.is_confirm(event) and clock > 0.6 + rows.size() * 0.35:
		close(0)
	return true


## 晨光被窗框切成四道，邊緣是軟的，裡面有灰塵慢慢飄。
func _draw_sun() -> void:
	var rise := 1.0 if is_instant else clampf(clock / 1.6, 0.0, 1.0)
	for layer: int in 3:
		# 三層由寬到窄疊起來，邊緣就不會一刀切。
		var slim := layer * 0.022
		for pane: int in 4:
			var from := pane / 4.0 + 0.012 + slim
			var to := (pane + 1) / 4.0 - 0.03 - slim
			var bright := Color(1.0, 0.80, 0.52, (0.10 + 0.012 * sin(clock * 0.8 + pane * 1.7)) * rise)
			draw_polygon(
				PackedVector2Array([
					SUNBEAM[0].lerp(SUNBEAM[1], from), SUNBEAM[0].lerp(SUNBEAM[1], to),
					SUNBEAM[3].lerp(SUNBEAM[2], to), SUNBEAM[3].lerp(SUNBEAM[2], from),
				]),
				PackedColorArray([bright, bright, Color(bright, 0.0), Color(bright, 0.0)])
			)
	for index: int in 26:
		var along := fposmod(index * 0.381 + clock * 0.018, 1.0)
		var across := fposmod(index * 0.618 + 0.04 * sin(clock * 0.5 + index), 1.0)
		var at := SUNBEAM[0].lerp(SUNBEAM[1], across).lerp(SUNBEAM[3].lerp(SUNBEAM[2], across), along)
		var lit := sin(along * PI) * (0.55 + 0.45 * sin(clock * 1.7 + index * 2.1)) * rise
		draw_rect(Rect2(at, Vector2.ONE), Color(1.0, 0.94, 0.78, lit * 0.85))


## 沒有等級，拿到天賦點就是升級：腳下亮一圈光，格子多亮一格。
func _draw_gain() -> void:
	var burst := clampf(clock / 1.1, 0.0, 1.0)
	var left := 1.0 - burst
	for index: int in 3:
		var wide := (18.0 + index * 16.0) * (0.4 + 1.6 * sqrt(burst))
		draw_set_transform(_hero_at, 0.0, Vector2(1.0, 0.5))
		draw_arc(Vector2.ZERO, wide, 0.0, TAU, 40, Color(GOLD, left * 0.9), 3.0 - index * 0.8, true)
	draw_set_transform(Vector2.ZERO)
	for index: int in 14:
		var turn := TAU * index / 14.0
		var foot := _hero_at + Vector2(cos(turn) * 20.0, sin(turn) * 10.0)
		var top := foot - Vector2(0, (30.0 + index * 5 % 23) * sqrt(burst) * 1.8)
		draw_line(top, top + Vector2(0, 14.0 * left), Color(GOLD, left), 1.6)
	var at := Vector2(26, 279)
	HudArt.panel(self, &"plate", GAIN)
	HudArt.frame(self, GAIN.grow(-2.0))
	HudArt.put(self, &"talent", at + Vector2(HudArt.width_of("天賦點　+%d" % points, 24) + 8.0, -14))
	# 先大一點再縮回來。
	var grown := 1.0 + 0.5 * maxf(0.0, 1.0 - clock * 4.0)
	draw_set_transform(at, 0.0, Vector2.ONE * grown)
	write(Vector2.ZERO, "天賦點　+%d" % points, 24, HudArt.GOLD, serif())
	draw_set_transform(Vector2.ZERO)
	for index: int in Talents.TREE.cap:
		var cell := Rect2(at + Vector2(index * 6.0, 12), Vector2(4.4, 9))
		var is_new := index >= total - points and index < total
		var tint := HudArt.BRASS if index < total else Color(CREAM, 0.16)
		if is_new:
			# 新的一格一格亮起來。
			var lit := clampf((clock - 0.35 - (index - total + points) * 0.25) * 4.0, 0.0, 1.0)
			tint = Color(CREAM, 0.16).lerp(Color(1.0, 0.95, 0.8), lit)
			draw_rect(cell.grow(5.0 * lit * (1.0 - lit) * 4.0), Color(GOLD, 0.35 * lit))
		draw_rect(cell, tint)
	var most := Talents.TREE.cap
	var beside := at + Vector2(most * 6.0 + 6.0, 21)
	write(beside, "%d／%d" % [total, most], 13, HudArt.TEXT)
	var words := "有 %d 點可以用，到櫃台翻開帳本" % Story.talent_points
	write(at + Vector2(0, 40), words, 12, HudArt.DIM)


func _draw() -> void:
	draw_rect(Rect2(0, 0, 640, 360), Color(0.05, 0.02, 0.06, 0.12))
	if title == "天亮了":
		_draw_sun()
	if points > 0:
		_draw_gain()
	# 靠右下角，不擋住窗外的晨光。
	var tall := 66.0 + rows.size() * 20.0
	var box := Rect2(372, 350.0 - tall, 254, tall)
	_rise()
	draw_rect(Rect2(box.position + Vector2(4, 6), box.size), Color(0, 0, 0, 0.4))
	HudArt.panel(self, &"page", box)
	write_center(Rect2(box.position + Vector2(0, 32), box.size), title, 20, HudArt.PRINT, serif())
	for index: int in rows.size():
		var seen := clampf((clock - 0.5 - index * 0.35) * 4.0, 0.0, 1.0)
		var at := box.position + Vector2(20, 60.0 + index * 20.0)
		var label: String = rows[index][0]
		var value: String = rows[index][1]
		if label == "":
			# 沒有標題的是上一行的說明，整行都給它。
			write(at + Vector2(0, -3), value, 11, Color(HudArt.PRINT, 0.8 * seen))
			continue
		if index > 0:
			draw_rect(Rect2(at + Vector2(0, -15), Vector2(214, 1)), Color(HudArt.PRINT, 0.16 * seen))
		write(at, label, 12, Color(HudArt.PRINT, 0.7 * seen), serif())
		# 客人的稱呼有長有短，太長就把後面的往右推。
		var gap := maxf(80.0, HudArt.width_of(label) + 8.0)
		write(at + Vector2(gap, 0), value, 14, Color(HudArt.PRINT, seen), serif())
	var end := 0.6 + rows.size() * 0.35
	_draw_stamp(box, clock - end)
	draw_set_transform(Vector2.ZERO)
	if clock > end:
		HudArt.hint(self, Vector2(190, 349), "%s　繼續" % confirm_name())


## 全部寫完，最後蓋章：由大縮到剛好，落下去才變深。
func _draw_stamp(box: Rect2, since: float) -> void:
	if since <= 0.0:
		return
	var press := clampf(since / 0.16, 0.0, 1.0)
	stamp(Vector2(box.end.x - 36.0, box.position.y + 36.0), fate, 1.7 - 0.7 * press, 0.85 * press)
