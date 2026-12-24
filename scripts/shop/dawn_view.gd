class_name DawnView
extends ShopView
## 結算。主線單做完就天亮。

const FATES: Array[String] = ["清除", "收押", "歸還"]

var rows: Array[Array] = []
var title := ""


func show_result(record: DreamRecord) -> void:
	title = "天亮了" if record.is_main else "結算"
	rows = [["%s的夢" % record.client, FATES[record.fate]]]
	match record.fate:
		DreamRecord.Fate.CLEARED:
			rows.append(["拿到", "%d 元" % (Story.MAIN_PAY if record.is_main else Story.RANDOM_PAY)])
			if record.is_main:
				rows.append(["天賦點", "%d" % Story.talent_points])
		DreamRecord.Fate.KEPT:
			rows.append(["架子", "%d／%d 格" % [Story.kept().size(), Story.SHELF_SIZE]])
			if record.is_main:
				rows.append(["學會", "貼背追擊"])
				rows.append(["烙印", "還有 3 晚"])
		DreamRecord.Fate.RETURNED:
			rows.append(["拿到", "夜班鞋" if record.is_main else "%d 個碎屑" % Story.RETURN_SHARDS])
	rows.append(["手上", "%d 元　%d 碎屑" % [Story.money, Story.shards]])
	if record.is_main:
		rows.append(["電話", "響了 %d 次，沒有人接" % Story.rings])
	open()
	if is_instant:
		close(0)
	else:
		await closed


func handle(event: InputEvent) -> bool:
	if ShopView.is_confirm(event) and clock > 0.6 + rows.size() * 0.35:
		close(0)
	return true


func _draw() -> void:
	# 靠右下角，不擋住窗外的晨光。
	var tall := 62.0 + rows.size() * 20.0
	var box := Rect2(372, 346.0 - tall, 254, tall)
	var fade := minf(clock * 2.0, 1.0)
	draw_rect(Rect2(0, 0, 640, 360), Color(0.05, 0.02, 0.06, 0.12 * fade))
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
