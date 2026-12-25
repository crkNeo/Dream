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
## 用按鍵選過之後，滑鼠要真的移開才算，不然碰一下桌子就搶走選擇。
static var _is_mouse_still := false
static var _mouse_at := Vector2.INF
static var _serif: SystemFont
static var _smooth: Dictionary[String, Texture2D] = {}

var clock := 0.0
## 上下左右都能選。搖桿改成每格讀一次，斜推才不會先算成橫推。
var is_grid := false


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	visible = false


func _process(delta: float) -> void:
	if visible:
		clock += delta
		if is_grid:
			_read_stick()
		queue_redraw()


func open() -> void:
	clock = 0.0
	# 搖桿可能在上一個介面關掉之後才放開。
	var pushed := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	_is_stick_ready = pushed.length() < 0.3
	visible = true
	queue_redraw()


func _read_stick() -> void:
	var pushed := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if not InputSetup.using_pad:
		return
	if pushed.length() < 0.3:
		_is_stick_ready = true
	elif pushed.length() > 0.8 and _is_stick_ready and clock >= 0.35:
		_is_stick_ready = false
		steer(pushed.normalized())


## 往哪個方向選，is_grid 的介面才會用到。
func steer(_way: Vector2) -> void:
	pass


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


## 上下左右都能選的介面用。沒動是零。左搖桿由 _read_stick 處理。
static func way_of(event: InputEvent) -> Vector2:
	if event is InputEventJoypadMotion:
		return Vector2.ZERO
	if event.is_echo():
		return Vector2.ZERO
	var across := ShopView.step_of(event)
	var button := event as InputEventJoypadButton
	if button != null and button.pressed and button.button_index == JOY_BUTTON_DPAD_UP:
		return Vector2.UP
	if button != null and button.pressed and button.button_index == JOY_BUTTON_DPAD_DOWN:
		return Vector2.DOWN
	var down := int(event.is_action_pressed("move_down")) - int(event.is_action_pressed("move_up"))
	return Vector2(across, down)


## 滑鼠真的移動了才回傳。
static func hover_of(event: InputEvent) -> InputEventMouseMotion:
	var stick := event as InputEventJoypadMotion
	# 搖桿放著也會飄一點點，和 InputSetup 一樣超過 0.3 才算。
	var is_pushed := stick != null and absf(stick.axis_value) > 0.3
	if event is InputEventKey or event is InputEventJoypadButton or is_pushed:
		_is_mouse_still = true
		_mouse_at = Vector2.INF
	var motion := event as InputEventMouseMotion
	if motion == null or not _is_mouse_still:
		return motion
	if _mouse_at == Vector2.INF:
		_mouse_at = motion.position
	if motion.position.distance_to(_mouse_at) < 6.0:
		return null
	_is_mouse_still = false
	return motion


static func confirm_name() -> String:
	return "B" if InputSetup.using_pad else "F"


static func cancel_name() -> String:
	return "Back" if InputSetup.using_pad else "Esc"


static func sides_name() -> String:
	return "左搖桿" if InputSetup.using_pad else "A／D"
