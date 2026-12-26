class_name TalkBox
extends ShopView
## 對話：主角在左、客人在右，中間像放著一盞提燈。說話的人亮，另一個人暗。

signal cue(name: StringName)

const SPEED := 26.0
const FOLDER := "res://art/portraits/"
const TALL := 318.0
const LOOK_UP := 0.34
const BOX := Rect2(130, 276, 380, 76)
const NAMES := {
	&"keeper": "代班掌櫃", &"ines": "Ines", &"paul": "Paul", &"theo": "Theo",
	&"grace": "Grace", &"walt": "Walt", &"mara": "Mara", &"oscar": "Oscar",
	&"lena": "Lena", &"former": "前任掌櫃", &"brother": "哥哥",
}

var lines: Array[StoryLines.Line] = []
var index := 0

var _shown := 0.0
var _guest := &""
## 從第幾句開始抬頭看你。-1 是這段都不會。
var _looks_up_at := -1
## 立繪亮度，慢慢變才不會閃。
var _keeper_light := 0.0
var _guest_light := 0.0
var _next_blink := 2.5
var _blink := 0.0


func _init() -> void:
	super()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_add_front(_draw_front)


## 燈是放下的，客人說到 looks_up_at 那一句會抬頭看你。
func say(new_lines: Array[StoryLines.Line], looks_up_at := -1) -> void:
	lines = new_lines
	_looks_up_at = looks_up_at
	index = 0
	_shown = 0.0
	_guest = &""
	for line: StoryLines.Line in lines:
		if line.who != StoryLines.NONE and line.who != StoryLines.KEEPER:
			_guest = line.who
	_keeper_light = 0.0
	_guest_light = 0.0
	open()
	_announce()
	if is_instant:
		while visible:
			advance()
	else:
		await closed


func current() -> StoryLines.Line:
	return lines[index]


## 字還沒出完就先出完，出完了就換下一句。
func advance() -> void:
	if not visible:
		return
	if _shown < current().text.length() and not is_instant:
		_shown = current().text.length()
		return
	index += 1
	_shown = 0.0
	if index >= lines.size():
		index = lines.size() - 1
		close(0)
	else:
		_announce()


func handle(event: InputEvent) -> bool:
	if ShopView.is_confirm(event):
		advance()
		return true
	return false


## 客人現在用哪一張臉。沒有第二張的照舊。
func face_of_guest() -> StringName:
	var file := "%s%s_knows.png" % [FOLDER, _guest]
	if _looks_up_at < 0 or index < _looks_up_at or not ResourceLoader.exists(file):
		return _guest
	return StringName("%s_knows" % _guest)


func _announce() -> void:
	if index == _looks_up_at:
		# 慢慢眨一下眼，睜開就看著你。換圖藏在閉著眼的時候。
		_blink = LOOK_UP
		_next_blink = 4.0
	if current().cue != &"":
		cue.emit(current().cue)


func _process(delta: float) -> void:
	super(delta)
	if not visible:
		return
	_shown = minf(_shown + SPEED * delta, current().text.length())
	var is_keeper := current().who == StoryLines.KEEPER
	_keeper_light = move_toward(_keeper_light, 1.0 if is_keeper else 0.32, delta * 5.0)
	_guest_light = move_toward(_guest_light, 1.0 if current().who == _guest else 0.32, delta * 5.0)
	_blink = maxf(_blink - delta, 0.0)
	_next_blink -= delta
	if _next_blink <= 0.0:
		_blink = 0.13
		_next_blink = randf_range(2.4, 5.5)


func _draw() -> void:
	var has_faces := current().who != StoryLines.NONE
	draw_rect(Rect2(0, 0, 640, 360), Color(0.03, 0.015, 0.045, 0.62 if has_faces else 0.35))
	if has_faces:
		_shine(Vector2(320, 240), 200.0)
		var fade := arrive()
		if _guest != &"":
			_draw_face(face_of_guest(), 644.0 - TALL * 0.75, _guest_light, false, fade)
		_draw_face(StoryLines.KEEPER, -4.0, _keeper_light, true, fade)
	var dark := Color(0.03, 0.015, 0.045, 0.85)
	shade(Rect2(0, 250, 640, 110), Color(dark, 0.0), dark)
	WoodFrame.draw(self, BOX.grow_individual(10, 8, 10, 6), false)


## 對話框裡的字。名牌掛在說話的人那一邊。
func _draw_front(on: Control) -> void:
	var speaker: String = NAMES.get(current().who, "")
	if speaker != "":
		var wide := HudArt.width_of(speaker, 13) + 26.0
		var is_keeper := current().who == StoryLines.KEEPER
		var left := BOX.position.x + 12.0 if is_keeper else BOX.end.x - 12.0 - wide
		var tab := Rect2(left, BOX.position.y - 15.0, wide, 23)
		HudArt.panel(on, &"page", tab)
		HudArt.center(on, Rect2(tab.position + Vector2(0, 16), tab.size), speaker, 13, HudArt.PRINT)
	# 先用整句算好在哪裡換行，字一個一個出來的時候才不會跳行。
	var font := ThemeDB.fallback_font
	var lines := TextParagraph.new()
	lines.width = BOX.size.x - 32.0
	lines.break_flags = HudArt.BREAKS
	lines.add_string(current().text, font, 15)
	for index: int in lines.get_line_count():
		var span := lines.get_line_range(index)
		var said := current().text.substr(span.x, mini(span.y, floori(_shown)) - span.x)
		if floori(_shown) > span.x:
			var at := BOX.position + Vector2(17, 28 + index * font.get_height(15))
			on.draw_string(font, at, said, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, HudArt.TEXT)
	if _shown >= current().text.length():
		var bob := roundf(sin(clock * 5.0) * 1.5)
		HudArt.put(on, &"goal", Vector2(BOX.end.x - 22.0, BOX.end.y - 20.0 + bob))


func _draw_face(who: StringName, left: float, light: float, flipped: bool, fade: float) -> void:
	# 客人抬頭看你的那一句，你不眨眼，不然看起來是兩個人一起閉眼。
	var is_shut := _blink > 0.0 and (who != StoryLines.KEEPER or index != _looks_up_at)
	var file := "%s%s%s.png" % [FOLDER, who, "_shut" if is_shut else ""]
	var picture := ShopView.smooth(file)
	var size_now := Vector2(TALL * 0.75, TALL)
	var top := 360.0 - TALL + (1.0 - light) * 6.0 + (1.0 - fade) * 14.0 + sin(clock * 1.3) * 0.8
	var tint := Color(light, light, light * 1.04 + 0.03, fade)
	if flipped:
		draw_set_transform(Vector2(left + size_now.x, top), 0.0, Vector2(-1, 1))
	else:
		draw_set_transform(Vector2(left, top), 0.0, Vector2.ONE)
	draw_texture_rect(picture, Rect2(Vector2.ZERO, size_now), false, tint)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
