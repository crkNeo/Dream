class_name ShopView
extends Control
## 鋪子裡疊在畫面上的介面：對話、當票、三選一、結算。

signal closed(value: int)

const INK := Color(0.23, 0.13, 0.18)
const PAPER := Color(0.90, 0.83, 0.67)
const CREAM := Color(0.95, 0.90, 0.80)
const GOLD := Color(1.0, 0.80, 0.45)
const DIM := Color(0.95, 0.90, 0.80, 0.55)

## 檢查和錄影用：不等玩家，字直接出完。
static var is_instant := false
static var _is_stick_ready := true
static var _serif: SystemFont
static var _smooth: Dictionary[String, Texture2D] = {}

var clock := 0.0


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	visible = false


func _process(delta: float) -> void:
	if visible:
		clock += delta
		queue_redraw()


func open() -> void:
	clock = 0.0
	visible = true
	queue_redraw()


func close(value: int) -> void:
	visible = false
	closed.emit(value)


## 回傳真表示這個輸入已經用掉。
func handle(_event: InputEvent) -> bool:
	return false


static func is_confirm(event: InputEvent) -> bool:
	if event.is_echo():
		return false
	var mouse := event as InputEventMouseButton
	if mouse != null:
		return mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT
	return event.is_action_pressed("interact") or event.is_action_pressed("dodge")


static func is_cancel(event: InputEvent) -> bool:
	return event.is_action_pressed("cancel") and not event.is_echo()


## 當票用的襯線字。
static func serif() -> Font:
	if _serif == null:
		_serif = SystemFont.new()
		_serif.font_names = PackedStringArray(["Noto Serif TC", "PMingLiU", "MingLiU", "serif"])
		_serif.fallbacks = [ThemeDB.fallback_font]
	return _serif


## 立繪縮小時要有縮圖層，邊緣才不會閃。
static func smooth(path: String) -> Texture2D:
	if not _smooth.has(path):
		var image := (load(path) as Texture2D).get_image()
		if image.is_compressed():
			image.decompress()
		image.generate_mipmaps()
		_smooth[path] = ImageTexture.create_from_image(image)
	return _smooth[path]


func write(at: Vector2, text: String, font_size: int, color: Color, font: Font = null) -> void:
	var used := font if font != null else ThemeDB.fallback_font
	draw_string(used, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


func write_center(
	box: Rect2, text: String, font_size: int, color: Color, font: Font = null
) -> void:
	var used := font if font != null else ThemeDB.fallback_font
	draw_string(
		used, box.position, text, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, font_size, color
	)


func write_wrapped(
	box: Rect2, text: String, font_size: int, color: Color, font: Font = null
) -> void:
	var used := font if font != null else ThemeDB.fallback_font
	var breaks := TextServer.BREAK_MANDATORY | TextServer.BREAK_GRAPHEME_BOUND
	var align := HORIZONTAL_ALIGNMENT_LEFT
	draw_multiline_string(
		used, box.position, text, align, box.size.x, font_size, -1, color, breaks
	)


## 由上往下變暗的底。
func shade(box: Rect2, from: Color, to: Color) -> void:
	var points := PackedVector2Array([
		box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)
	])
	draw_polygon(points, PackedColorArray([from, from, to, to]))


## 往左 -1、往右 1、沒動 0。搖桿要回到中間才算下一次，不會一推就衝到底。
static func step_of(event: InputEvent) -> int:
	var stick := event as InputEventJoypadMotion
	if stick != null:
		if stick.axis != JOY_AXIS_LEFT_X:
			return 0
		if absf(stick.axis_value) < 0.3:
			_is_stick_ready = true
		elif absf(stick.axis_value) > 0.6 and _is_stick_ready:
			_is_stick_ready = false
			return 1 if stick.axis_value > 0.0 else -1
		return 0
	var button := event as InputEventJoypadButton
	if button != null and button.pressed:
		var pressed := button.button_index
		return int(pressed == JOY_BUTTON_DPAD_RIGHT) - int(pressed == JOY_BUTTON_DPAD_LEFT)
	if event.is_echo():
		return 0
	return int(event.is_action_pressed("move_right")) - int(event.is_action_pressed("move_left"))


static func confirm_name() -> String:
	return "B" if InputSetup.using_pad else "F"


static func cancel_name() -> String:
	return "Back" if InputSetup.using_pad else "Esc"


static func sides_name() -> String:
	return "左搖桿" if InputSetup.using_pad else "A／D"
