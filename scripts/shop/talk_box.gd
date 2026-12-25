class_name TalkBox
extends ShopView
## 對話：主角在左、客人在右，中間像放著一盞提燈。說話的人亮，另一個人暗。

signal cue(name: StringName)

const SPEED := 26.0
const FOLDER := "res://art/portraits/"
const TALL := 318.0
const NAMES := {
	&"keeper": "代班掌櫃", &"ines": "Ines", &"paul": "Paul", &"theo": "Theo",
	&"grace": "Grace"
}

var lines: Array[StoryLines.Line] = []
var index := 0

var _shown := 0.0
var _guest := &""
## 立繪亮度，慢慢變才不會閃。
var _keeper_light := 0.0
var _guest_light := 0.0
var _next_blink := 2.5
var _blink := 0.0
var _glow := GradientTexture2D.new()


func _init() -> void:
	super()
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 0.62, 0.28, 0.42))
	ramp.set_color(1, Color(1.0, 0.45, 0.2, 0.0))
	_glow.gradient = ramp
	_glow.fill = GradientTexture2D.FILL_RADIAL
	_glow.fill_from = Vector2(0.5, 0.5)
	_glow.fill_to = Vector2(1.0, 0.5)


func say(new_lines: Array[StoryLines.Line]) -> void:
	lines = new_lines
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


func _announce() -> void:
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
	var fade := minf(clock * 4.0, 1.0)
	var has_faces := current().who != StoryLines.NONE
	draw_rect(Rect2(0, 0, 640, 360), Color(0.03, 0.015, 0.045, (0.62 if has_faces else 0.35) * fade))
	if has_faces:
		draw_texture_rect(_glow, Rect2(120, 40, 400, 400), false, Color(1, 1, 1, fade))
		if _guest != &"":
			_draw_face(_guest, 644.0 - TALL * 0.75, _guest_light, false, fade)
		_draw_face(StoryLines.KEEPER, -4.0, _keeper_light, true, fade)
	var dark := Color(0.03, 0.015, 0.045, 0.9 * fade)
	shade(Rect2(0, 236, 640, 46), Color(dark, 0.0), dark)
	draw_rect(Rect2(0, 282, 640, 78), dark)
	var left := 150.0
	if has_faces:
		var speaker: String = NAMES.get(current().who, "")
		write(Vector2(left, 290), speaker, 12, Color(GOLD, fade))
		draw_line(Vector2(left, 296), Vector2(left + 340, 296), Color(GOLD, 0.35 * fade), 0.5)
	var text := current().text.left(floori(_shown))
	write_wrapped(Rect2(left, 316, 344, 40), text, 15, Color(CREAM, fade))
	if _shown >= current().text.length() and fmod(clock, 1.0) < 0.65:
		write(Vector2(500, 346), "▼", 9, GOLD)


func _draw_face(who: StringName, left: float, light: float, flipped: bool, fade: float) -> void:
	var file := "%s%s%s.png" % [FOLDER, who, "_shut" if _blink > 0.0 else ""]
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
