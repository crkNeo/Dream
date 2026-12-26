class_name SignView
extends TicketView
## 第九晚：自己的那張當票。抵押品那一欄慢慢浮出字來，旁邊有一支筆。
## 按住，名字一筆一筆寫完；或把筆放下。不預選，也不催。

const PLEDGE := "我已經不在了。"
const NAME := "代 班 掌 櫃"
const FIFTH := "11.02"
## 字浮出來多久、簽名要按多久。
const RISE := 3.2
const WRITE := 2.6

## 簽了幾成。檢查自己填 is_down。
var part := 0.0
var is_down := false
var is_scripted := false


func ask() -> bool:
	is_mine = true
	is_held = false
	jobs.clear()
	part = 0.0
	is_down = false
	act = -1
	open()
	if is_instant:
		var said := instant_answer
		instant_answer = 0
		close(said)
		return said == 1
	return await closed == 1


func handle(event: InputEvent) -> bool:
	if clock > RISE and part <= 0.0 and event.is_action_pressed(&"interact"):
		close(0)
	return true


func _process(delta: float) -> void:
	super(delta)
	if not visible or clock < RISE:
		return
	if not is_scripted:
		is_down = Input.is_action_pressed(&"skill_1")
	# 放開就停在那裡慢慢淡掉，寫完才算。
	part = move_toward(part, 1.0 if is_down else 0.0, delta / (WRITE if is_down else 0.8))
	if part >= 1.0:
		close(1)


func _hint() -> String:
	if clock < RISE:
		return ""
	var keys := ["X", "B"] if InputSetup.using_pad else ["左鍵", "F"]
	# 簽了會怎樣要先說清楚，但是不說哪個好。
	return "按住 %s　簽名，再當一次那件大衣　　%s　把筆放下，開門" % keys


func _draw() -> void:
	super()
	var rise := smoothstep(1.0, RISE, clock)
	draw_set_transform(Vector2(320, 168), -0.012, Vector2.ONE)
	var left := BOX.position - Vector2(320, 168) + Vector2(182, 0)
	var font := ShopView.serif()
	var red := Color(0.62, 0.1, 0.14)
	write(left + Vector2(48, 134), PLEDGE, 15, Color(red, rise), font)
	# 第五個日期是空格，簽了才會寫上去。
	var gap := left + Vector2(62, 188)
	draw_rect(Rect2(gap - Vector2(3, 12), Vector2(42, 16)), Color(INK, 0.6 * rise), false, 0.8)
	write(gap, FIFTH.left(floori(part * 6.0)), 13, Color(INK, 0.85), font)
	# 名字一筆一筆寫。
	var name_at := left + Vector2(48, 104)
	draw_rect(Rect2(name_at - Vector2(2, 14), Vector2(130, 18)), Color(PAPER, rise))
	draw_line(name_at + Vector2(-2, 5), name_at + Vector2(196, 5), Color(INK, 0.55), 0.7)
	var shown := NAME.left(floori(part * (NAME.length() + 1)))
	write(name_at, shown, 17, INK, font)
	if clock > RISE:
		var wide := font.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
		_draw_pen(name_at + Vector2(wide + 4.0, 0))
	draw_set_transform(Vector2.ZERO)


func _draw_pen(tip: Vector2) -> void:
	var wave := Vector2(sin(clock * 19.0), cos(clock * 23.0)) * 1.4 if is_down else Vector2(26, -8)
	var at := tip + wave
	draw_line(at, at + Vector2(5, -9), Color(0.16, 0.12, 0.14), 2.0, true)
	draw_line(at + Vector2(5, -9), at + Vector2(24, -42), Color(0.08, 0.06, 0.09), 5.5, true)
	draw_line(at + Vector2(6, -11), at + Vector2(22, -39), Color(0.78, 0.55, 0.28), 1.2, true)
