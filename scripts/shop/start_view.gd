class_name StartView
extends ShopView
## 有存檔時，一開遊戲先問要接著玩還是重來。重來要按兩次。

var index := 0
var is_sure := false


## 回傳真表示要重來。
func ask() -> bool:
	index = 0
	is_sure = false
	open()
	return await closed == 1


func handle(event: InputEvent) -> bool:
	if clock < 0.4:
		return true
	var next := clampi(index + ShopView.step_of(event), 0, 1)
	var motion := ShopView.hover_of(event)
	var mouse := event as InputEventMouseButton
	if motion != null and _at(motion.position) >= 0:
		next = _at(motion.position)
	elif mouse != null and mouse.double_click:
		# 滑鼠連點兩下不算按兩次。
		return true
	if next != index:
		index = next
		is_sure = false
	elif ShopView.is_cancel(event):
		is_sure = false
	elif ShopView.is_confirm(event) and (mouse == null or _at(mouse.position) == index):
		if index == 0 or is_sure:
			close(index)
		else:
			is_sure = true
	return true


func _box(option: int) -> Rect2:
	return Rect2(126 + option * 204, 196, 184, 52)


func _at(point: Vector2) -> int:
	for option: int in 2:
		if _box(option).has_point(point):
			return option
	return -1


func _draw() -> void:
	var fade := minf(clock * 1.6, 1.0)
	write_center(Rect2(0, 128, 640, 20), "夢境鋪子", 34, Color(GOLD, fade), serif())
	var titles: Array[String] = ["繼續", "從第一晚開始"]
	var notes: Array[String] = ["第 %d 晚　%d 元" % [Story.night, Story.money], "現在的進度會收起來"]
	if Story.is_too_new:
		titles[0] = "離開遊戲"
		notes[0] = "存檔比這版遊戲新，請先更新"
	for option: int in 2:
		var box := _box(option)
		var light := (1.0 if option == index else 0.5) * fade
		draw_rect(box, Color(0.10, 0.07, 0.13, fade))
		draw_rect(box, Color(GOLD, light), false, 1.0 + float(option == index))
		var line := Rect2(box.position + Vector2(0, 23), box.size)
		write_center(line, titles[option], 15, Color(CREAM, light), serif())
		line.position.y += 18.0
		write_center(line, notes[option], 10, Color(CREAM, light))
	var hint := "%s　選擇　　%s　決定" % [sides_name(), confirm_name()]
	if is_sure:
		hint = "真的要重來嗎？　再按一次 %s" % confirm_name()
	write_center(Rect2(0, 340, 640, 20), hint, 12, GOLD if is_sure else Color(DIM, 0.7 * fade))
