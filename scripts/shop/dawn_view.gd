class_name DawnView
extends ShopView
## 結算。主線單做完就天亮。

const FATES: Array[String] = ["清除", "收押", "歸還"]

var rows: Array[Array] = []
var title := ""
## 這次拿到幾點天賦，和總共拿過幾點。
var points := 0
var total := 0

var _hero_at := Vector2.ZERO


func show_result(record: DreamRecord, hero_at := Vector2.ZERO) -> void:
	_hero_at = hero_at
	points = record.points
	total = Story.talent_points + Story.talents.taken.size()
	title = "天亮了" if record.is_main else "結算"
	rows = [["%s的夢" % record.client, FATES[record.fate]]]
	match record.fate:
		DreamRecord.Fate.CLEARED:
			rows.append(["拿到", "%d 元" % record.earned])
			if record.is_left:
				rows.append(["留下", Commission.thing_of(record.client_id)])
		DreamRecord.Fate.KEPT:
			var room := ["架子", Story.kept().size(), Story.SHELF_SIZE]
			if record.stored:
				room = ["庫房", Shelf.stored().size(), Shelf.ROOM]
			rows.append([room[0], "%d／%d 格" % [room[1], room[2]]])
			var skill := Links.taught(record.client_id, record.gift)
			if skill != &"":
				rows.append(["學會", Links.title_of(skill)])
				rows.append(["按鍵", "先放上架子" if record.stored else "到架子上裝"])
			if record.client_id in Commission.REGULARS:
				rows.append(["烙印", "還有 %d 晚" % Shelf.BRAND])
		DreamRecord.Fate.RETURNED:
			if record.is_main:
				_add_legend(Gear.find_base(Commission.legend_of(record.client_id)))
			else:
				var kind: String = Gear.SHARD_NAMES.get(record.picked, "")
				rows.append(["拿到", "%d 個%s碎屑" % [record.earned, kind]])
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
func _add_legend(legend: GearBase) -> void:
	var is_worn := Story.worn.any(
		func(item: GearItem) -> bool: return item != null and item.base == legend
	)
	rows.append(["拿到", legend.title])
	rows.append(["放在", "身上，已經換好了" if is_worn else "木箱"])


func handle(event: InputEvent) -> bool:
	if ShopView.is_confirm(event) and clock > 0.6 + rows.size() * 0.35:
		close(0)
	return true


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
	var fade := minf(clock * 4.0, 1.0)
	var at := Vector2(24, 268)
	shade(Rect2(0, 236, 372, 40), Color(0.05, 0.02, 0.06, 0.0), Color(0.05, 0.02, 0.06, 0.82 * fade))
	draw_rect(Rect2(0, 276, 372, 84), Color(0.05, 0.02, 0.06, 0.82 * fade))
	# 先大一點再縮回來。
	var grown := 1.0 + 0.5 * maxf(0.0, 1.0 - clock * 4.0)
	draw_set_transform(at, 0.0, Vector2.ONE * grown)
	write(Vector2.ZERO, "天賦點　+%d" % points, 24, Color(GOLD, fade), serif())
	draw_set_transform(Vector2.ZERO)
	for index: int in Talents.TREE.cap:
		var cell := Rect2(at + Vector2(index * 6.0, 12), Vector2(4.4, 9))
		var is_new := index >= total - points and index < total
		var tint := Color(GOLD, 0.6 * fade) if index < total else Color(CREAM, 0.13 * fade)
		if is_new:
			# 新的一格一格亮起來。
			var lit := clampf((clock - 0.35 - (index - total + points) * 0.25) * 4.0, 0.0, 1.0)
			tint = Color(CREAM, 0.13 * fade).lerp(Color(1.0, 0.95, 0.8), lit)
			draw_rect(cell.grow(5.0 * lit * (1.0 - lit) * 4.0), Color(GOLD, 0.35 * lit))
		draw_rect(cell, tint)
	var most := Talents.TREE.cap
	var beside := at + Vector2(most * 6.0 + 6.0, 21)
	write(beside, "%d／%d" % [total, most], 13, Color(CREAM, fade))
	var words := "有 %d 點可以用，到櫃台翻開帳本" % Story.talent_points
	write(at + Vector2(0, 40), words, 12, Color(CREAM, 0.8 * fade))


func _draw() -> void:
	# 靠右下角，不擋住窗外的晨光。
	var tall := 62.0 + rows.size() * 20.0
	var box := Rect2(372, 346.0 - tall, 254, tall)
	var fade := minf(clock * 2.0, 1.0)
	draw_rect(Rect2(0, 0, 640, 360), Color(0.05, 0.02, 0.06, 0.12 * fade))
	if points > 0:
		_draw_gain()
	draw_rect(Rect2(box.position + Vector2(4, 6), box.size), Color(0, 0, 0, 0.4 * fade))
	draw_rect(box, Color(PAPER, fade))
	draw_rect(box.grow(-5), Color(INK, 0.6 * fade), false, 1.0)
	write_center(Rect2(box.position + Vector2(0, 32), box.size), title, 20, Color(INK, fade), serif())
	for index: int in rows.size():
		var seen := clampf((clock - 0.5 - index * 0.35) * 4.0, 0.0, 1.0)
		var at := box.position + Vector2(24, 58.0 + index * 20.0)
		var label: String = rows[index][0]
		var value: String = rows[index][1]
		write(at, label, 12, Color(INK, 0.65 * seen), serif())
		write(at + Vector2(84, 0), value, 14, Color(INK, seen), serif())
	if clock > 0.6 + rows.size() * 0.35:
		write_center(Rect2(0, 350, 640, 20), "%s　繼續" % confirm_name(), 12, CREAM)
