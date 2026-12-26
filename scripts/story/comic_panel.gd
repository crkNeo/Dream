class_name ComicPanel
extends Node2D
## 漫畫的一格。形狀就是外框，裡面的畫會動：雨在下、人在呼吸、門自己打開。
## 圖的座標是原圖的像素（1344 x 756），外框的座標是畫面（640 x 360）。
## 鏡頭寫成 Vector3：看著哪一點（x、y）、這一格的寬度裝得下多少原圖（z）。

const FULL := Vector2(1344, 756)
const FOLDER := "res://art/story/open/"
const DARK := Color(0.015, 0.01, 0.025)
const COLD := Color(0.62, 0.8, 0.95)
const WARM := Color(1.0, 0.68, 0.3)
const RAIN := 150
## 剛出現時花多久站定。
const ENTER := 0.16

static var _halo: Texture2D

var shape := PackedVector2Array()
var scene := &""
var from := Vector3.ZERO
var to := Vector3.ZERO
## 鏡頭從 from 走到 to 要幾秒。
var pace := 8.0
## 從哪個方向滑進來。
var slide := Vector2.ZERO
var rim := Color(0.06, 0.04, 0.08)
## 被壓暗多少，注意力才會留在該看的那一格。
var dim := 0.0
## 剛響的那一下，整格亮起來。
var flash := 0.0
## 走到哪一步：-1 到 1，腳和燈擺在不同的地方。
var gait := 0.0
## 走廊的紅燈多亮。
var red := 0.0
## 這一格出現多久了。
var age := 0.0

var _clock := 0.0
var _window := ComicSheet.new()
var _lens := Node2D.new()
var _under := ComicSheet.new()
var _main := ComicSheet.new()
var _mid := ComicSheet.new()
var _light := ComicSheet.new()
var _front := ComicSheet.new()
var _edge := ComicSheet.new()
var _warp := ShaderMaterial.new()
## 圖要自己留著：畫完就沒人拿著的話，引擎會先把它收掉，畫面變成一片白。
var _art: Dictionary[String, Texture2D] = {}


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	if _halo == null:
		_halo = make_halo()
	_warp.shader = load("res://shaders/story_warp.gdshader") as Shader
	_window.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	_window.paint = func(on: ComicSheet) -> void: on.draw_colored_polygon(shape, DARK)
	add_child(_window)
	_window.add_child(_lens)
	for sheet: ComicSheet in [_under, _main, _mid, _light, _front]:
		_lens.add_child(sheet)
	_light.material = CanvasItemMaterial.new()
	(_light.material as CanvasItemMaterial).blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_main.material = _warp
	_edge.paint = _paint_edge
	add_child(_edge)
	_bend([])
	_dress()


## 中間亮、往外慢慢淡掉的一圈光。
static func make_halo() -> GradientTexture2D:
	var halo := GradientTexture2D.new()
	halo.width = 256
	halo.height = 256
	halo.fill = GradientTexture2D.FILL_RADIAL
	halo.fill_from = Vector2(0.5, 0.5)
	halo.fill_to = Vector2(1.0, 0.5)
	halo.gradient = Gradient.new()
	halo.gradient.offsets = PackedFloat32Array([0.0, 0.35, 0.7, 1.0])
	halo.gradient.colors = PackedColorArray([
		Color.WHITE, Color(1, 1, 1, 0.5), Color(1, 1, 1, 0.13), Color(1, 1, 1, 0),
	])
	return halo


## 每一格畫面叫一次。
func tick(delta: float, clock: float) -> void:
	age += delta
	_clock = clock
	var into := clampf(age / ENTER, 0.0, 1.0)
	into = 1.0 - pow(1.0 - into, 3.0)
	position = slide * (1.0 - into)
	# 一兩格就站定，太慢會透出底下的紙。
	modulate.a = clampf(age / 0.05, 0.0, 1.0)
	_aim()
	_move()
	_light.modulate = Color(1, 1, 1, _shine())
	for sheet: ComicSheet in [_window, _under, _main, _mid, _light, _front, _edge]:
		sheet.queue_redraw()


func box() -> Rect2:
	var all := Rect2(shape[0], Vector2.ZERO)
	for at: Vector2 in shape:
		all = all.expand(at)
	return all


func _picture(title: String) -> Texture2D:
	if not _art.has(title):
		_art[title] = load(FOLDER + title) as Texture2D
	return _art[title]


func _show(sheet: ComicSheet, title: String) -> void:
	var what := _picture(title)
	sheet.paint = func(on: ComicSheet) -> void:
		on.draw_texture_rect(what, Rect2(Vector2.ZERO, FULL), false)


## 這一格由後往前用哪幾張圖。
func _dress() -> void:
	match scene:
		&"bed", &"give", &"phone":
			_show(_main, "phone.png" if scene == &"phone" else "bed.png")
			_under.paint = _paint_rain
			_mid.paint = _paint_blink
			_light.paint = _paint_room
		&"hall":
			_show(_main, "hall.jpg")
			_show(_light, "hall_red.jpg")
		&"door":
			_show(_main, "door_open.jpg")
			_mid.paint = _paint_door
			_light.paint = _paint_lantern
		&"man", &"stir":
			_show(_main, "man.jpg")
			_light.paint = _paint_lantern
		&"rise":
			_show(_main, "man.jpg")
			_main.material = null
			_light.paint = _paint_lantern
			_front.paint = _paint_back
			_front.material = _warp
		&"eyes":
			_show(_main, "eyes.jpg")
			_light.paint = _paint_flames
		&"coat":
			_show(_main, "coat.jpg")
			_show(_mid, "coat_ines.png")
			_mid.material = _warp
			_show(_light, "coat_glow.jpg")
			# 他的燈在這一邊，照得到大衣的正面。
			_front.material = _light.material
			_front.paint = func(on: ComicSheet) -> void:
				var beat := 0.9 + 0.1 * sin(_clock * 9.0) * sin(_clock * 5.3)
				_halo_at(on, Vector2(700, 800), 640.0, Color(WARM, 0.34 * beat))


## 鏡頭不會拍到圖的外面。
func _aim() -> void:
	var part := smoothstep(0.0, pace, age)
	var look := from.lerp(to, part)
	if scene == &"coat":
		look = _dive(look)
	var frame := box()
	var half := Vector2(look.z, look.z * frame.size.y / frame.size.x) * 0.5
	var at := Vector2(look.x, look.y)
	for axis: int in 2:
		at[axis] = clampf(at[axis], minf(half[axis], FULL[axis] * 0.5),
			maxf(FULL[axis] - half[axis], FULL[axis] * 0.5))
	var zoom := frame.size.x / look.z
	_lens.transform = Transform2D(0.0, Vector2.ONE * zoom, 0.0, frame.get_center() - at * zoom)


## 每一列：中心、半徑、推多少、縮多少。
func _bend(rows: Array) -> void:
	var spots := PackedVector4Array()
	var pushes := PackedVector2Array()
	var pinches := PackedFloat32Array()
	for index: int in 6:
		var row := (rows[index] if index < rows.size() else [Vector2.ZERO, Vector2.ONE]) as Array
		var at := row[0] as Vector2
		var reach := row[1] as Vector2
		spots.append(Vector4(at.x, at.y, reach.x, reach.y))
		pushes.append(row[2] as Vector2 if row.size() > 2 else Vector2.ZERO)
		pinches.append(0.0)
	_warp.set_shader_parameter(&"spots", spots)
	_warp.set_shader_parameter(&"pushes", pushes)
	_warp.set_shader_parameter(&"pinches", pinches)


# --- 怎麼動 ---------------------------------------------------------------


func _move() -> void:
	match scene:
		&"bed", &"give":
			var given := _given()
			_bend(_breath(Vector2(850, 470), Vector2(790, 200)) + [
				[Vector2(570, 625), Vector2(120, 80), Vector2(5.0, -5.0) * given],
				[Vector2(330, 600), Vector2(150, 70), Vector2(2.0, -3.0) * given],
			])
		&"phone":
			_bend(_breath(Vector2(850, 480), Vector2(870, 200)))
		&"man":
			# 每一格的腳、燈和頭都換一點，才像真的在走。
			var swing := sin(_clock * 1.3) * 3.0
			_bend([
				[Vector2(590, 690), Vector2(48, 60), Vector2(6, -22) * gait],
				[Vector2(692, 680), Vector2(56, 60), Vector2(12, 24) * gait],
				[Vector2(583, 540), Vector2(60, 90), Vector2(-16.0 * gait + swing, 0)],
				[Vector2(672, 130), Vector2(80, 80), Vector2(9.0 * gait, 3)],
				[Vector2(748, 440), Vector2(40, 70), Vector2(14.0 * gait, 0)],
			])
		&"stir":
			# 牆邊那件大衣動了一下。
			var stir := smoothstep(0.35, 1.5, age)
			_bend([
				[Vector2(335, 520), Vector2(80, 80), Vector2(10, -44) * stir],
				[Vector2(385, 685), Vector2(60, 40), Vector2(-26, -12) * stir],
				[Vector2(490, 630), Vector2(60, 40), Vector2(-18, -24) * stir],
			])
		&"rise":
			# 先是垂著的袖子，站直了才張開。
			var droop := 1.0 - smoothstep(0.9, 2.0, age)
			_bend([
				[Vector2(560, 285), Vector2(130, 130), Vector2(95, 150) * droop],
				[Vector2(1045, 295), Vector2(130, 130), Vector2(-95, 150) * droop],
			])
		&"eyes":
			_move_eyes()
		&"coat":
			_move_coat()


## 呼吸：胸口往上，頭慢半拍跟著。
func _breath(chest: Vector2, head: Vector2) -> Array:
	var beat := _clock * 2.1
	return [
		[chest, Vector2(130, 190), Vector2(0, -3.4 * sin(beat))],
		[head, Vector2(120, 120), Vector2(1.6 * sin(_clock * 0.7), -2.6 * sin(beat - 0.7))],
	]


## 手機在誰手上：0 在他那邊，1 在她那邊。
func _given() -> float:
	if scene == &"give":
		return 1.0 - smoothstep(0.3, 1.8, age)
	return smoothstep(1.4, 3.4, age)


func _move_eyes() -> void:
	# 眼睛睜大，瞳孔發抖。
	var wide := smoothstep(0.1, 0.6, age)
	var jolt := Vector2(sin(_clock * 23.0), cos(_clock * 17.0)) * 1.3
	jolt.x += 3.0 * smoothstep(2.4, 2.6, age) - 3.0 * smoothstep(3.4, 3.6, age)
	_bend([
		[Vector2(449, 398), Vector2(46, 46), jolt], [Vector2(894, 398), Vector2(46, 46), jolt],
		[Vector2(450, 330), Vector2(110, 26), Vector2(0, -5.0 * wide)],
		[Vector2(890, 330), Vector2(110, 26), Vector2(0, -5.0 * wide)],
		[Vector2(520, 245), Vector2(120, 34), Vector2(3.0, -5.0) * wide],
		[Vector2(830, 245), Vector2(120, 34), Vector2(-3.0, -5.0) * wide],
	])


func _move_coat() -> void:
	# 顏色慢慢變成遊戲裡那件的紫，接手時才認得出是同一件。
	_main.modulate = Color.WHITE.lerp(Color(0.86, 0.66, 1.25), smoothstep(0.8, 2.6, age))
	var sway := sin(_clock * 1.1)
	_bend([
		[Vector2(370, 335), Vector2(90, 90), Vector2(0, 5.0 * sway)],
		[Vector2(980, 340), Vector2(90, 90), Vector2(0, 5.0 * sin(_clock * 1.1 - 0.6))],
		[Vector2(680, 640), Vector2(220, 80), Vector2(6.0 * sin(_clock * 0.9), 0)],
	])


## 先停著讓人看清楚，再衝進空的領口。
func _dive(look: Vector3) -> Vector3:
	var part := pow(clampf((age - pace) / 1.2, 0.0, 1.0), 3.0)
	var at := Vector2(look.x, look.y).lerp(Vector2(672, 170), smoothstep(0.0, 0.5, part))
	return Vector3(at.x, at.y, look.z * pow(1.0 / 13.0, part))


## 光那一層多亮。
func _shine() -> float:
	if scene == &"hall":
		return red
	if scene == &"coat":
		# 口袋一長一短地閃，和開場、第九晚同一個拍子。
		var beat := fmod(maxf(age - 0.4, 0.0), 1.6)
		return float(age >= 0.4 and (beat < 0.22 or absf(beat - 0.5) < 0.11))
	return 1.0


# --- 畫 -------------------------------------------------------------------


func _paint_edge(on: ComicSheet) -> void:
	if flash > 0.0:
		on.draw_colored_polygon(shape, Color(COLD, 0.4 * flash))
	if dim > 0.0:
		on.draw_colored_polygon(shape, Color(DARK, dim))
	if rim.a <= 0.0:
		return
	var line := shape.duplicate()
	line.append(shape[0])
	line.append(shape[1])
	on.draw_polyline(line, rim, 1.8, true)


func _halo_at(on: ComicSheet, at: Vector2, reach: float, tint: Color) -> void:
	var area := Rect2(at - Vector2.ONE * reach, Vector2.ONE * reach * 2.0)
	on.draw_texture_rect(_halo, area, false, tint)


## 紙上的框是黑的，夢和黑頁裡的框是灰的。
static func rim_of(night: float) -> Color:
	return Color(0.06, 0.04, 0.08).lerp(Color(0.5, 0.44, 0.42, 0.45), night)


## 固定的亂數，同一格每次都一樣。
static func luck(index: int, salt: float) -> float:
	return fposmod(sin(index * 12.9898 + salt * 78.233) * 43758.5453, 1.0)


func _paint_rain(on: ComicSheet) -> void:
	on.draw_texture_rect(_picture("pane.jpg"), Rect2(Vector2.ZERO, FULL), false)
	var way := Vector2(-0.42, 1.0).normalized()
	for index: int in RAIN:
		var depth := luck(index, 1.0)
		var travel := fposmod(_clock * (0.9 + depth * 0.9) + luck(index, 2.0), 1.0)
		var at := Vector2(290.0 + luck(index, 3.0) * 560.0, -90.0) + way * travel * 580.0
		var tint := Color(0.55, 0.68, 0.8, 0.16 + 0.42 * depth)
		on.draw_line(at, at + way * (24.0 + 52.0 * depth), tint, 0.9 + depth, true)


## 檯燈微微晃，手機的冷光一明一暗。
func _paint_room(on: ComicSheet) -> void:
	var lamp := 0.05 + 0.02 * sin(_clock * 2.3) + 0.012 * sin(_clock * 7.1)
	_halo_at(on, Vector2(1245, 330), 260.0, Color(WARM, lamp))
	if scene == &"phone":
		_halo_at(on, Vector2(930, 235), 90.0 + 150.0 * flash, Color(COLD, 0.12 + 0.4 * flash))
		return
	var cold := 0.15 + 0.07 * sin(_clock * 2.0)
	_halo_at(on, Vector2(560, 625) + Vector2(5, -5) * _given(), 170.0, Color(COLD, cold))


## 眨眼：眼皮的顏色蓋下來，底下一條睫毛。
func _paint_blink(on: ComicSheet) -> void:
	var shut := 1.0 - smoothstep(0.05, 0.12, absf(fmod(age, 4.1) - 2.9))
	# 特寫看得太清楚，貼上去的眼皮會露餡，只有遠一點的才眨。
	if shut <= 0.0 or (scene != &"phone" and to.z < 1000.0):
		return
	var eyes: Array = [[Vector2(770, 211), Vector2(21, 9)], [Vector2(721, 221), Vector2(13, 8)]]
	var skin := Color(0.68, 0.44, 0.29)
	if scene == &"phone":
		eyes = [[Vector2(881, 197), Vector2(17, 8)], [Vector2(934, 204), Vector2(10, 8)]]
		skin = Color(0.70, 0.47, 0.35)
	for eye: Array in eyes:
		var at := eye[0] as Vector2
		var reach := eye[1] as Vector2
		var lid := PackedVector2Array()
		var lash := PackedVector2Array()
		for index: int in 13:
			var side := index / 6.0 - 1.0
			var arch := sqrt(maxf(1.0 - side * side, 0.0)) * reach.y
			lid.append(at + Vector2(side * reach.x, -arch))
			lash.append(at + Vector2(side * reach.x, lerpf(-arch, arch * 0.75, shut)))
		var edge := lash.duplicate()
		edge.reverse()
		on.draw_colored_polygon(lid + edge, skin)
		on.draw_polyline(lash, Color(0.05, 0.02, 0.04), 2.4, true)


## 門開了多少。
func opened() -> float:
	var part := smoothstep(1.1, 3.3, age)
	return part * part * (3.0 - 2.0 * part)


## 關著的那張蓋在開著的上面，門自己轉開。
func _paint_door(on: ComicSheet) -> void:
	var part := opened()
	var stay := 1.0 - smoothstep(0.0, 0.55, part)
	var shut := _picture("door_shut.jpg")
	if stay > 0.0:
		# 門洞那一塊不能淡，不然會看到兩扇門。
		for area: Rect2 in [
			Rect2(0, 0, 550, 756), Rect2(795, 0, 549, 756), Rect2(550, 0, 245, 138),
			Rect2(550, 598, 245, 158),
		]:
			on.draw_texture_rect_region(shut, area, area, Color(1, 1, 1, stay))
		# 門還關著，光只從門縫漏出來一點，越遠越暗。
		var far := Color(DARK, 0.92 * stay)
		var near := Color(DARK, 0.25 * stay)
		on.draw_polygon(
			PackedVector2Array([Vector2(400, 606), Vector2(944, 606), Vector2(944, 756), Vector2(400, 756)]),
			PackedColorArray([near, near, far, far])
		)
	if part <= 0.0:
		on.draw_texture_rect_region(shut, Rect2(550, 138, 245, 461), Rect2(550, 138, 245, 461))
		return
	_draw_leaf(on, shut, Rect2(550, 138, 245, 461), 1.0)
	var warm := smoothstep(0.35, 1.0, part)
	_draw_leaf(on, _picture("door_leaf.png"), Rect2(553, 134, 116, 467), warm, true)


## 門板。切成一條一條畫，貼圖才不會歪。
func _draw_leaf(
	on: ComicSheet, art: Texture2D, area: Rect2, fade: float, is_slanted := false
) -> void:
	var part := opened()
	var free := lerpf(795.0, 669.0, part)
	for index: int in 12:
		var corners := PackedVector2Array()
		var spots := PackedVector2Array()
		for side: Array in [[index, 0.0], [index + 1, 0.0], [index + 1, 1.0], [index, 1.0]]:
			var along := (side[0] as int) / 12.0
			var down := side[1] as float
			var top := lerpf(138.0, lerpf(134.0, 169.0, along), part)
			var bottom := lerpf(599.0, lerpf(601.0, 568.0, along), part)
			corners.append(Vector2(lerpf(551.0, free, along), lerpf(top, bottom, down)))
			var at := area.position + area.size * Vector2(along, down)
			if is_slanted:
				at.y = lerpf(134.0 + 35.0 * along, 601.0 - 33.0 * along, down)
			spots.append(at / FULL)
		on.draw_colored_polygon(corners, Color(1, 1, 1, fade), spots, art)


func _paint_lantern(on: ComicSheet) -> void:
	var beat := 0.9 + 0.1 * sin(_clock * 9.0) * sin(_clock * 5.3)
	if scene != &"door":
		_halo_at(on, Vector2(583, 540), 210.0, Color(WARM, 0.3 * beat))
		_halo_at(on, Vector2(583, 540), 60.0, Color(WARM, 0.35 * beat))
		return
	var part := opened()
	if part > 0.0:
		var power := 0.42 * smoothstep(0.3, 1.0, part) * beat
		_halo_at(on, Vector2(738, 384), 250.0 + 180.0 * part, Color(WARM, power))
	_halo_at(on, Vector2(672, 604), 190.0, Color(WARM, 0.16 * beat * (1.0 - part)))


## 大衣就在牠躺著的地方站起來，擋在提燈的人和她中間。
func _paint_back(on: ComicSheet) -> void:
	var up := smoothstep(0.0, 1.5, age)
	# 腳邊不動，往上長高。
	var tall := Vector2(1.0, lerpf(0.22, 1.0, up))
	on.draw_set_transform_matrix(
		Transform2D(0.0, tall, 0.0, Vector2(404, 730)) * Transform2D(0.0, -Vector2(806, 640))
	)
	var area := Rect2(Vector2.ZERO, FULL)
	on.draw_texture_rect(_picture("coat_back.png"), area, false, Color(1.15, 1.0, 0.98))
	on.draw_set_transform_matrix(Transform2D.IDENTITY)


## 瞳孔裡那盞燈越來越近。
func _paint_flames(on: ComicSheet) -> void:
	var near := smoothstep(0.0, 4.0, age)
	var beat := 0.85 + 0.15 * sin(_clock * 13.0) * sin(_clock * 7.0)
	for at: Vector2 in [Vector2(449, 398), Vector2(894, 398)]:
		_halo_at(on, at, 26.0 + 58.0 * near, Color(1.0, 0.6, 0.2, 0.85 * beat))
		_halo_at(on, at, 7.0 + 17.0 * near, Color(1.0, 0.86, 0.6, near * beat))
	_halo_at(on, Vector2(672, 400), 620.0, Color(1.0, 0.5, 0.2, 0.1 * near * beat))
