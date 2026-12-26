class_name StartView
extends ShopView
## 有存檔時，一開遊戲先問要接著玩還是重來。重來要按兩次。
## 背景是標題圖：那條走廊、擋路的大衣、遠處一盞燈。左上角整塊是黑的，字和選項都放那裡。

const CORRIDOR := preload("res://art/story/title.jpg")
## 胸前口袋的手機在閃。大衣背對我們，只看得到光照在牆上和地上。
const PHONE_GLOW := preload("res://art/story/title_glow.png")
const TITLE_AT := Vector2(38, 92)

var index := 0
var is_sure := false


func _init() -> void:
	super()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_add_front(_draw_front)


## 開場打完出標題時也畫這張。part 0 到 1，鏡頭慢慢往那盞燈靠近。
static func draw_corridor(on: CanvasItem, fade: float, part: float, now: float) -> void:
	var size_now := Vector2(640, 360) * (1.0 + 0.06 * part)
	var box := Rect2((Vector2(640, 360) - size_now) * Vector2(0.5, 0.5), size_now)
	on.draw_texture_rect(CORRIDOR, box, false, Color(1, 1, 1, fade))
	# 和開場口袋的節奏一樣，一次閃兩下。
	var beat := fmod(now, 1.6)
	var pulse := maxf(1.0 - absf(beat - 0.11) / 0.16, 1.0 - absf(beat - 0.5) / 0.16)
	on.draw_texture_rect(PHONE_GLOW, box, false, Color(1, 1, 1, maxf(pulse, 0.0) * 0.3 * fade))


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
	return Rect2(38, 122 + option * 62, 178, 50)


func _at(point: Vector2) -> int:
	for option: int in 2:
		if _box(option).has_point(point):
			return option
	return -1


func _draw() -> void:
	draw_rect(Rect2(0, 0, 640, 360), Color(0.03, 0.015, 0.04))
	draw_corridor(self, arrive(), 0.5 - 0.5 * cos(clock * 0.12), clock)
	# 遠處那盞燈一明一暗。
	_shine(Vector2(325, 181), 46.0, arrive() * (0.6 + 0.25 * sin(clock * 1.9)))
	write(TITLE_AT, "夢境鋪子", 40, Color(HudArt.GOLD, arrive()), serif())


func _draw_front(on: Control) -> void:
	var titles: Array[String] = ["繼續", "從第一晚開始"]
	var notes: Array[String] = ["第 %d 晚　%d 元" % [Story.night, Story.money], "現在的進度會收起來"]
	if Story.is_too_new:
		titles[0] = "離開遊戲"
		notes[0] = "存檔比這版遊戲新，請先更新"
	for option: int in 2:
		var box := _box(option)
		var is_here := option == index
		HudArt.button(on, box, is_here, 1.0 if is_here else 0.8)
		var line := Rect2(box.position + Vector2(0, 23), box.size)
		HudArt.center(on, line, titles[option], 15, HudArt.GOLD if is_here else HudArt.TEXT, serif())
		line.position.y += 17.0
		HudArt.center(on, line, notes[option], 10, HudArt.TEXT if is_here else HudArt.DIM)
	var hint := "%s　選擇　　%s　決定" % [sides_name(), confirm_name()]
	if is_sure:
		hint = "真的要重來嗎？　再按一次 %s" % confirm_name()
	HudArt.hint(on, Vector2(320, 349), hint, HudArt.GOLD if is_sure else HudArt.TEXT)
