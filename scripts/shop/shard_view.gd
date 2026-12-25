class_name ShardView
extends ShopView
## 歸還散客的夢，自己選要哪一種碎屑。打散拿得多，歸還拿得準。

const USES: Array[String] = ["重洗全部詞綴", "加一條詞綴", "重刷一條", "拿掉一條"]

var count := 0
var index := 0


## 回傳第幾種，-1 是先不要。
func ask(how_many: int) -> int:
	count = how_many
	index = 0
	open()
	return await closed


func handle(event: InputEvent) -> bool:
	if clock < 0.35:
		return true
	var motion := ShopView.hover_of(event)
	var mouse := event as InputEventMouseButton
	if motion != null:
		index = _at(motion.position) if _at(motion.position) >= 0 else index
	elif ShopView.is_cancel(event):
		close(-1)
	elif ShopView.is_confirm(event):
		if mouse == null:
			close(index)
		elif not mouse.double_click and _at(mouse.position) >= 0:
			close(_at(mouse.position))
	else:
		index = clampi(index + ShopView.step_of(event), 0, Gear.SHARDS.size() - 1)
	return true


func _box(card: int) -> Rect2:
	return Rect2(44.0 + card * 140.0, 150, 132, 74)


func _at(point: Vector2) -> int:
	for card: int in Gear.SHARDS.size():
		if _box(card).has_point(point):
			return card
	return -1


func _draw() -> void:
	var fade := minf(clock * 3.0, 1.0)
	draw_rect(Rect2(0, 0, 640, 360), Color(0.035, 0.02, 0.055, 0.92 * fade))
	var ask_words := "他說要謝謝你。%d 個碎屑，要哪一種？" % count
	write_center(Rect2(0, 118, 640, 20), ask_words, 16, Color(CREAM, fade), serif())
	for card: int in Gear.SHARDS.size():
		var kind := Gear.SHARDS[card]
		var box := _box(card)
		var tint := Gear.SHARD_TINTS[kind]
		var light := (1.0 if card == index else 0.55) * fade
		draw_rect(box, Color(0.10, 0.07, 0.13, 0.95 * fade))
		draw_rect(box, Color(GOLD, fade) if card == index else Color(CREAM, 0.3 * fade), false, 1.0)
		var line := Rect2(box.position + Vector2(0, 26), box.size)
		write_center(line, Gear.SHARD_NAMES[kind], 16, Color(tint, light), serif())
		line.position.y += 18.0
		write_center(line, USES[card], 11, Color(CREAM, light))
		line.position.y += 18.0
		write_center(line, "手上 %d 個" % Story.bits.get(kind, 0), 10, Color(CREAM, 0.7 * light))
	var hint := "%s　選擇　　%s　決定　　%s　先不要" % [sides_name(), confirm_name(), cancel_name()]
	write_center(Rect2(0, 262, 640, 20), hint, 12, Color(DIM, 0.7 * fade))
