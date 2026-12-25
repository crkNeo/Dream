class_name TicketView
extends ShopView
## 一張當票。客人當面遞的只有一張，委託牆上的可以左右翻。
## 牆上的還能用碎屑改詞綴。收下回傳第幾張，不收回傳 -1。

signal changed

const BOX := Rect2(96, 42, 448, 252)
const SHARD_WORDS: Dictionary[StringName, String] = {
	&"fear": "全部重洗", &"desire": "加一條", &"repeat": "換掉一條", &"wake": "拿掉一條"
}

## 我的當票上被塗掉的日期。
const SCRATCHED: Array[String] = ["11.02", "1.19", "4.07", "8.30"]

var jobs: Array[Commission] = []
## 開場那張：自己的當票，只能看。
var is_mine := false
var index := 0
var is_signing := false
## 看手上這張，可以退掉。按兩次才算數。
var is_held := false
## 自動檢查用：下一次要怎麼回答，-1 是先不要。
var instant_answer := 0
## 選到哪一種碎屑，-1 是還在挑單子。
var act := -1

var _refusal := ""
var _is_sure := false


func _init() -> void:
	super()
	is_grid = true


func show_mine() -> void:
	is_mine = true
	is_held = false
	jobs.clear()
	await _wait()


## 客人站在櫃台前，當面簽。
func sign(job: Commission) -> int:
	is_mine = false
	is_signing = true
	is_held = false
	jobs = [job]
	index = 0
	return await _wait()


func pick(new_jobs: Array[Commission]) -> int:
	is_mine = false
	is_signing = false
	is_held = false
	jobs = new_jobs
	index = 0
	return await _wait()


## 手上做到一半的單子。退掉回傳 0，留著回傳 -1。
func hold(job: Commission) -> int:
	is_mine = false
	is_signing = false
	is_held = true
	jobs = [job]
	index = 0
	return await _wait()


func _wait() -> int:
	act = -1
	_is_sure = false
	_refusal = ""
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
	var way := ShopView.way_of(event)
	if way != Vector2.ZERO:
		steer(way)
	elif ShopView.is_cancel(event) and not is_mine:
		if act < 0:
			close(-1)
		act = -1
		_refusal = ""
	elif ShopView.is_confirm(event):
		# 滑鼠連點兩下不算按兩次。
		if is_held and not (_is_sure and (mouse == null or not mouse.double_click)):
			_is_sure = mouse == null or BOX.has_point(mouse.position)
		elif mouse != null and not is_mine:
			_click(mouse.position)
		elif act >= 0:
			_craft()
		else:
			close(index)
	return true


## 左右換單子，往下到碎屑那一排。
func steer(way: Vector2) -> void:
	_refusal = ""
	if not _can_craft():
		return
	if way.y > 0.5:
		act = maxi(act, 0)
	elif way.y < -0.5:
		act = -1
	elif act >= 0:
		act = clampi(act + roundi(way.x), 0, Gear.SHARDS.size() - 1)
	else:
		index = posmod(index + roundi(way.x), jobs.size())


func _can_craft() -> bool:
	return not is_mine and not is_signing and not is_held


func _click(point: Vector2) -> void:
	if BOX.has_point(point):
		close(index)
		return
	for card: int in Gear.SHARDS.size() if _can_craft() else 0:
		if _act_box(card).has_point(point):
			act = card
			_craft()


func _craft() -> void:
	_refusal = jobs[index].craft(Gear.SHARDS[act])
	if _refusal == "":
		changed.emit()


func _act_box(card: int) -> Rect2:
	return Rect2(BOX.position.x + card * 113.0, 300, 109, 30)


func _draw() -> void:
	var rise := 1.0 - pow(1.0 - minf(clock * 2.6, 1.0), 3.0)
	draw_rect(Rect2(0, 0, 640, 360), Color(0.03, 0.015, 0.045, 0.72 * rise))
	draw_set_transform(Vector2(320, 168 + (1.0 - rise) * 60.0), -0.012, Vector2.ONE)
	_draw_paper(Rect2(BOX.position - Vector2(320, 168), BOX.size))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for card: int in Gear.SHARDS.size() if _can_craft() else 0:
		_draw_act(card, rise)
	write_center(Rect2(0, 350, 640, 20), _hint(), 12, Color(CREAM, rise))


func _hint() -> String:
	if is_mine:
		return "%s　收起來" % confirm_name()
	if _refusal != "":
		return _refusal
	if is_held:
		var ask := "再按一次就退掉" if _is_sure else "退掉（撿到的都留著）"
		return "%s　%s　　%s　留著，繼續做" % [confirm_name(), ask, cancel_name()]
	if act >= 0:
		return "%s　用碎屑改　　%s　回到單子" % [confirm_name(), cancel_name()]
	var words := "%s　%s　　%s　先不要" % [
		confirm_name(), "蓋章收下" if is_signing else "接下", cancel_name()
	]
	if _can_craft():
		words += "　　%s　換一張（%d／%d）" % [sides_name(), index + 1, jobs.size()]
		words += "　　%s　改單子" % ("往下推" if InputSetup.using_pad else "S")
	return words


func _draw_act(card: int, rise: float) -> void:
	var kind := Gear.SHARDS[card]
	var box := _act_box(card)
	var light := (0.4 if jobs[index].refusal(kind) != "" else 1.0) * rise
	draw_rect(box, Color(0.10, 0.07, 0.13, 0.95 * rise))
	var is_picked := card == act
	var edge := Color(GOLD, rise) if is_picked else Color(CREAM, light * 0.35)
	draw_rect(box, edge, false, 2.0 if is_picked else 1.0)
	var title := "%s碎屑 %d" % [Gear.SHARD_NAMES[kind], Story.bits.get(kind, 0)]
	var tint := Color(Gear.SHARD_TINTS[kind], light)
	write_center(Rect2(box.position + Vector2(0, 13), box.size), title, 11, tint)
	var below := Rect2(box.position + Vector2(0, 26), box.size)
	write_center(below, SHARD_WORDS[kind], 9, Color(CREAM, light * 0.8))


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
	elif job.affixes.is_empty():
		var middle := Rect2(frame.position + Vector2(0, 104), frame.size)
		write_center(middle, "？", 56, Color(INK, 0.45), serif())
	else:
		_draw_marks(job, frame)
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
	if is_mine:
		_field(left + Vector2(0, 104), "立票人", "（我的簽名）")
		_field(left + Vector2(0, 134), "抵押品", "")
		_field(left + Vector2(0, 164), "期　限", "")
		_scratch(left + Vector2(62, 164))
		_stamp(left + Vector2(212, 206), "代班")
		return
	_field(left + Vector2(0, 98), "立票人", job.client)
	_field(left + Vector2(0, 118), "抵押品", _pledge_of(job))
	_field(left + Vector2(0, 138), "地　點", Commission.PLACES[job.place])
	_field(left + Vector2(0, 158), "期　限", "三晚")
	_field(left + Vector2(0, 178), "深　度", _depth_of(job))
	write_wrapped(Rect2(left + Vector2(0, 200), Vector2(180, 40)), "「%s」" % job.note, 12, INK, font)
	var kind := "生客" if job.is_main else "散客"
	_stamp(left + Vector2(212, 210), "熟客" if job.client_id in Commission.REGULARS else kind)


## 我的當票上有好幾個日期，每個都塗掉了，看不出是什麼。
func _scratch(at: Vector2) -> void:
	for index: int in SCRATCHED.size():
		var from := at + Vector2(index * 45.0, 0)
		write(from, SCRATCHED[index], 13, Color(INK, 0.75), serif())
		for row: int in 5:
			var y := -9.0 + row * 2.3
			var lean := 1.6 if row % 2 == 0 else -1.6
			draw_line(from + Vector2(-3, y - lean), from + Vector2(35, y + lean), INK, 1.3, true)


## 主線的客人連同一樣東西一起押。散客的寫出收押會拿到什麼，才挑得到想要的。
func _pledge_of(job: Commission) -> String:
	if job.is_main:
		return "%s，和「%s」" % [Commission.thing_of(job.client_id), job.dream]
	var support := Links.find(job.gift)
	var inside := Links.title_of(job.gift) if support == null else support.title
	return "一個夢，裡面有「%s」" % inside


func _depth_of(job: Commission) -> String:
	var words := "第 %d 階" % job.tier
	if job.life() > 1.0:
		words += "　體力 %.1f 倍　傷害 %.1f 倍" % [job.life(), job.harm()]
	return words


## 詞綴寫在相框的位置：散客本來就沒有照片。
func _draw_marks(job: Commission, frame: Rect2) -> void:
	var marks := job.marks()
	var step := frame.size.y / maxi(marks.size(), 4)
	for row: int in marks.size():
		var at := frame.position + Vector2(8, 15 + row * step)
		write(at, marks[row].title, 13, INK, serif())
		write(at + Vector2(0, 13), marks[row].harder, 10, Color(INK, 0.8))
		write(at + Vector2(0, 25), marks[row].better, 10, Color(0.14, 0.34, 0.42))


func _field(at: Vector2, label: String, value: String) -> void:
	write(at, label, 11, Color(INK, 0.7), serif())
	write(at + Vector2(48, 0), value, 14 if value.length() < 14 else 11, INK, serif())
	draw_line(at + Vector2(46, 5), at + Vector2(244, 5), Color(INK, 0.55), 0.7)


func _stamp(at: Vector2, text: String) -> void:
	var red := Color(0.70, 0.13, 0.16, 0.8)
	draw_arc(at, 24.0, 0.0, TAU, 40, red, 2.0, true)
	draw_arc(at, 20.0, 0.0, TAU, 40, red, 0.8, true)
	write_center(Rect2(at + Vector2(-24, 6), Vector2(48, 20)), text, 15, red, serif())
