class_name TicketView
extends ShopView
## 一張當票。客人當面遞的只有一張，委託牆上的可以左右翻。
## 收下回傳第幾張，不收回傳 -1。

const BOX := Rect2(96, 46, 448, 252)

var jobs: Array[Commission] = []
## 開場那張：自己的當票，只能看。
var is_mine := false
var index := 0
var is_signing := false
## 自動檢查用：下一次要怎麼回答，-1 是先不要。
var instant_answer := 0


func show_mine() -> void:
	is_mine = true
	jobs.clear()
	await _wait()


## 客人站在櫃台前，當面簽。
func sign(job: Commission) -> int:
	is_mine = false
	is_signing = true
	jobs = [job]
	index = 0
	return await _wait()


func pick(new_jobs: Array[Commission]) -> int:
	is_mine = false
	is_signing = false
	jobs = new_jobs
	index = 0
	return await _wait()


func _wait() -> int:
	open()
	if is_instant:
		var said := instant_answer
		instant_answer = 0
		close(said)
		return said
	return await closed


func handle(event: InputEvent) -> bool:
	if clock < 0.35:
		return true
	var mouse := event as InputEventMouseButton
	if mouse != null and not is_mine and not BOX.has_point(mouse.position):
		return true
	if ShopView.is_confirm(event):
		close(index)
	elif ShopView.is_cancel(event) and not is_mine:
		close(-1)
	elif jobs.size() > 1:
		index = posmod(index + ShopView.step_of(event), jobs.size())
	return true


func _draw() -> void:
	var rise := 1.0 - pow(1.0 - minf(clock * 2.6, 1.0), 3.0)
	draw_rect(Rect2(0, 0, 640, 360), Color(0.03, 0.015, 0.045, 0.72 * rise))
	draw_set_transform(Vector2(320, 172 + (1.0 - rise) * 60.0), -0.012, Vector2.ONE)
	_draw_paper(Rect2(BOX.position - Vector2(320, 172), BOX.size))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var hint := "%s　收起來" % confirm_name()
	if not is_mine:
		hint = "%s　%s　　%s　先不要" % [confirm_name(), "蓋章收下" if is_signing else "接下", cancel_name()]
		if jobs.size() > 1:
			hint += "　　%s　換一張（%d／%d）" % [sides_name(), index + 1, jobs.size()]
	write_center(Rect2(0, 330, 640, 20), hint, 12, Color(CREAM, rise))


func _draw_paper(box: Rect2) -> void:
	draw_rect(Rect2(box.position + Vector2(4, 6), box.size), Color(0, 0, 0, 0.45))
	draw_rect(box, PAPER)
	# 防偽的波浪底紋。
	for row: int in 42:
		var points := PackedVector2Array()
		for step: int in 57:
			var x := step * 8.0
			var y := row * 6.0 + 3.0 + sin(x * 0.03 + row * 0.35) * 2.2
			points.append(box.position + Vector2(x, clampf(y, 0.0, box.size.y)))
		draw_polyline(points, Color(0.72, 0.60, 0.48, 0.35), 0.5, true)
	draw_rect(box.grow(-6), Color(INK, 0.8), false, 1.4)
	draw_rect(box.grow(-9), Color(INK, 0.5), false, 0.6)
	# 左邊的肖像。
	var frame := Rect2(box.position + Vector2(22, 46), Vector2(138, 184))
	draw_rect(frame, Color(0.95, 0.90, 0.77))
	var job: Commission = null if is_mine else jobs[index]
	var who := StoryLines.KEEPER if is_mine else job.client_id
	if who != &"":
		var picture := ShopView.smooth("res://art/portraits/%s_print.png" % who)
		draw_texture_rect(picture, frame, false)
	else:
		var middle := Rect2(frame.position + Vector2(0, 104), frame.size)
		write_center(middle, "？", 56, Color(INK, 0.45), serif())
	draw_rect(frame, INK, false, 1.0)
	draw_rect(frame.grow(2.5), Color(INK, 0.5), false, 0.5)
	var font := ShopView.serif()
	var left := box.position + Vector2(182, 0)
	write(box.position + Vector2(22, 32), "夢　境　鋪　子", 13, INK, font)
	var number := "第 〇〇〇 號" if is_mine else "第 %d 號" % job.number
	draw_string(
		font, left + Vector2(0, 32), number, HORIZONTAL_ALIGNMENT_RIGHT, 244, 11, Color(INK, 0.8)
	)
	write(left + Vector2(0, 72), "當　票", 26, INK, font)
	_field(left + Vector2(0, 104), "立票人", "（我的簽名）" if is_mine else job.client)
	_field(left + Vector2(0, 134), "抵押品", "" if is_mine else "一個夢：%s" % job.dream)
	_field(left + Vector2(0, 164), "期　限", "日期被塗掉了" if is_mine else "三晚")
	if not is_mine:
		write_wrapped(Rect2(left + Vector2(0, 194), Vector2(180, 40)), "「%s」" % job.note, 12, INK, font)
	_stamp(left + Vector2(212, 206), "代班" if is_mine else ("熟客" if job.is_main else "散客"))


func _field(at: Vector2, label: String, value: String) -> void:
	write(at, label, 11, Color(INK, 0.7), serif())
	write(at + Vector2(48, 0), value, 14, INK, serif())
	draw_line(at + Vector2(46, 5), at + Vector2(244, 5), Color(INK, 0.55), 0.7)


func _stamp(at: Vector2, text: String) -> void:
	var red := Color(0.70, 0.13, 0.16, 0.8)
	draw_arc(at, 24.0, 0.0, TAU, 40, red, 2.0, true)
	draw_arc(at, 20.0, 0.0, TAU, 40, red, 0.8, true)
	write_center(Rect2(at + Vector2(-24, 6), Vector2(48, 20)), text, 15, red, serif())
