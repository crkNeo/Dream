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
static var _serif: Font
static var _lamp: GradientTexture2D
static var _smooth: Dictionary[String, Texture2D] = {}

var clock := 0.0
## 上下左右都能選。搖桿改成每格讀一次，斜推才不會先算成橫推。
var is_grid := false


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# 介面零件是像素圖，放大要利。有立繪的畫面自己改成平滑。
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false


func _process(delta: float) -> void:
	if visible:
		clock += delta
		if is_grid:
			_read_stick()
		modulate.a = arrive()
		queue_redraw()


func open() -> void:
	clock = 0.0
	# 搖桿可能在上一個介面關掉之後才放開。
	var pushed := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	_is_stick_ready = pushed.length() < 0.3
	if not visible:
		Sounds.play(&"ui_page")
	visible = true
	modulate.a = arrive()
	queue_redraw()


func _read_stick() -> void:
	var pushed := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if not InputSetup.using_pad:
		return
	if pushed.length() < 0.3:
		_is_stick_ready = true
	elif pushed.length() > 0.8 and _is_stick_ready and clock >= 0.35:
		_is_stick_ready = false
		Sounds.play(&"ui_move")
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


## 標題用的粗字。內文是專案設定裡的那一套，同一家的，細一點。
static func serif() -> Font:
	if _serif == null:
		_serif = load("res://art/fonts/GenRyuMin2TW-H.otf") as Font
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
	var align := HORIZONTAL_ALIGNMENT_LEFT
	draw_multiline_string(
		used, box.position, text, align, box.size.x, font_size, -1, color, HudArt.BREAKS
	)


## 進場走到哪裡，0 到 1。檢查和錄影不等，一開就到。
func arrive() -> float:
	return 1.0 if is_instant else 1.0 - pow(1.0 - minf(clock / 0.32, 1.0), 3.0)


## 桌上的東西從下面一點點升上來。燈光底不動，所以先畫 _dusk 再叫這個。
func _rise(on: CanvasItem = self) -> void:
	on.draw_set_transform(Vector2(0, (1.0 - arrive()) * 16.0))


## 後面的鋪子暗下來，桌上留一盞燈。
func _dusk(power: float, lamp_at := Vector2(320, 150), on: CanvasItem = self) -> void:
	on.draw_rect(Rect2(0, 0, 640, 360), Color(0.035, 0.02, 0.055, power))
	_shine(lamp_at, 330.0, 0.5 + sin(clock * 1.7) * 0.02, on)


## 一盞燈照下來的暖光。
func _shine(at: Vector2, reach: float, power := 1.0, on: CanvasItem = self) -> void:
	if _lamp == null:
		var ramp := Gradient.new()
		ramp.set_color(0, Color(1.0, 0.62, 0.28, 0.42))
		ramp.set_color(1, Color(1.0, 0.45, 0.2, 0.0))
		_lamp = GradientTexture2D.new()
		_lamp.gradient = ramp
		_lamp.fill = GradientTexture2D.FILL_RADIAL
		_lamp.fill_from = Vector2(0.5, 0.5)
		_lamp.fill_to = Vector2(1.0, 0.5)
	var box := Rect2(at - Vector2.ONE * reach, Vector2.ONE * reach * 2.0)
	on.draw_texture_rect(_lamp, box, false, Color(1, 1, 1, power))


## 左上角的票根，和鋪子、夢裡同一張：這是哪裡，手上有多少。
func _head(title: String, icon: StringName, count: String, aside := "") -> void:
	var at := HudArt.stub(self, Vector2(6, 6), 22.0).position
	write(at + Vector2(1, 18), title, 17, HudArt.PRINT, serif())
	var left := at.x + 129.0 - HudArt.width_of(count)
	write(Vector2(left, at.y + 17.0), count, 12, HudArt.PRINT)
	HudArt.put(self, icon, Vector2(left - 15.0, at.y + 6.0))
	HudArt.say(self, Vector2(162, 32), aside, HudArt.DIM, 11)


## 最下面兩行：選到的是什麼，和每個鍵做什麼。每個畫面都在同一個高度。
func _foot(words: String, hint: String, tint := HudArt.TEXT) -> void:
	if words != "":
		var left := 320.0 - HudArt.width_of(words) * 0.5
		HudArt.say(self, Vector2(maxf(left, 6.0), 327), words)
	HudArt.hint(self, Vector2(320, 349), hint, tint)


## 墊在下面、畫大圖的一層：要平滑，才不會有鋸齒。
func _add_under(paint: Callable) -> void:
	var under := Control.new()
	under.set_anchors_preset(Control.PRESET_FULL_RECT)
	under.mouse_filter = Control.MOUSE_FILTER_IGNORE
	under.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	under.show_behind_parent = true
	under.draw.connect(paint.bind(under))
	draw.connect(under.queue_redraw)
	add_child(under)


## 疊在上面、只畫像素零件的一層。立繪要平滑，零件要利，不能在同一層畫。
func _add_front(paint: Callable) -> void:
	var front := Control.new()
	front.set_anchors_preset(Control.PRESET_FULL_RECT)
	front.mouse_filter = Control.MOUSE_FILTER_IGNORE
	front.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	front.draw.connect(paint.bind(front))
	draw.connect(front.queue_redraw)
	add_child(front)


## 蓋在紙上的圓章。
func stamp(at: Vector2, text: String, grown := 1.0, light := 0.8) -> void:
	var red := Color(0.70, 0.13, 0.16, light)
	draw_arc(at, 24.0 * grown, 0.0, TAU, 40, red, 2.0, true)
	draw_arc(at, 20.0 * grown, 0.0, TAU, 40, red, 0.8, true)
	var wide := 48.0 * grown
	var box := Rect2(at + Vector2(-wide * 0.5, 6.0 * grown), Vector2(wide, 20))
	write_center(box, text, roundi(15.0 * grown), red, serif())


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
