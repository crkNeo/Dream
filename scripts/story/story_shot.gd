class_name StoryShot
extends ComicPanel
## 過場大圖：整個畫面一張圖，裡面的東西會動。圖層由 tools/cut_scenes.py 拆好。
## 醒來、沒有等的那班車、車窗、翻過去的手機、他蹲下來、再當一次。

## 鏡頭從哪裡到哪裡、走幾秒。
const CAMERAS: Dictionary[StringName, Array] = {
	&"wake": [Vector3(672, 378, 1344), Vector3(790, 440, 1010), 6.0],
	&"bus": [Vector3(672, 378, 1344), Vector3(700, 340, 1090), 14.0],
	&"car": [Vector3(672, 378, 1344), Vector3(640, 350, 1060), 14.0],
	&"phone": [Vector3(560, 420, 1180), Vector3(430, 500, 900), 11.0],
	&"crouch": [Vector3(640, 378, 1344), Vector3(530, 300, 1000), 11.0],
	&"sign": [Vector3(672, 420, 1160), Vector3(560, 520, 760), 5.5],
}
const FADE := 0.8
## 手機響七下，一下幾秒。
const RING := 1.1
const RINGS := 7
## 公車後面那條路，全部往這一點縮小。
const FAR := Vector2(668, 326)
const PANES: Array[PackedVector2Array] = [
	[Vector2(0, 0), Vector2(72, 0), Vector2(72, 76), Vector2(0, 84)],
	[Vector2(118, 0), Vector2(320, 0), Vector2(316, 88), Vector2(118, 80)],
	[Vector2(0, 104), Vector2(72, 102), Vector2(70, 316), Vector2(0, 322)],
	[Vector2(118, 112), Vector2(326, 108), Vector2(326, 298), Vector2(120, 316)],
]
const BUS_PANES: Array[PackedVector2Array] = [
	[Vector2(0, 130), Vector2(70, 150), Vector2(66, 530), Vector2(0, 540)],
	[Vector2(118, 160), Vector2(230, 196), Vector2(228, 440), Vector2(108, 530)],
	[Vector2(1114, 186), Vector2(1226, 152), Vector2(1236, 520), Vector2(1122, 466)],
	[Vector2(1280, 146), Vector2(1344, 126), Vector2(1344, 530), Vector2(1282, 524)],
]
## 兩支雨刷的軸、多長。
const PIVOTS: Array[Vector2] = [Vector2(482, 458), Vector2(872, 462)]
const REACH := 438.0
const WIPE := 1.5
const WIPE_EVERY := 2.8
const WIPE_LOW := 0.2
const WIPE_HIGH := -1.66
## 圖上的雨刷本來就斜這麼多。
const WIPE_REST := -0.33
## 第五格的四個角：左、上、右、下。
const FIFTH: Array[Vector2] = [
	Vector2(514, 556), Vector2(542, 546), Vector2(561, 563), Vector2(532, 573),
]
const INK := Color(0.09, 0.07, 0.08)

## 淡入淡出，由放它的人決定什麼時候走。
var _is_leaving := false
var _gone := 0.0
var _is_crisp_here := false


## 放一張大圖在某一層。夢裡是低解析度，圖蓋滿之後才切成清楚的。
static func play(on: Node, title: StringName, layer := 2) -> StoryShot:
	var shot := StoryShot.new()
	shot.scene = title
	shot.shape = PackedVector2Array([
		Vector2.ZERO, Vector2(640, 0), Vector2(640, 360), Vector2(0, 360),
	])
	var camera := CAMERAS[title]
	shot.from = camera[0]
	shot.to = camera[1]
	shot.pace = camera[2]
	shot.rim = Color.TRANSPARENT
	var canvas := CanvasLayer.new()
	canvas.layer = layer
	on.add_child(canvas)
	canvas.add_child(shot)
	shot.add_child(_shade())
	# 第一格還沒有算鏡頭，先不要看到。
	shot.modulate.a = 0.0
	return shot


## 下面暗一點，字壓在手和方向盤上也看得清楚。
static func _shade() -> TextureRect:
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color(DARK, 0.0), Color(DARK, 0.62), Color(DARK, 0.85)])
	fade.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	var paper := GradientTexture2D.new()
	paper.gradient = fade
	paper.fill_to = Vector2(0, 1)
	var shade := TextureRect.new()
	shade.texture = paper
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.position = Vector2(0, 226)
	shade.size = Vector2(640, 134)
	return shade


## 淡出，然後自己消失。
func leave() -> void:
	if _is_leaving:
		return
	_is_leaving = true


func _process(delta: float) -> void:
	tick(delta, _clock + delta)
	if _is_leaving:
		_gone += delta
		if _gone >= FADE:
			# 整張淡掉了才變回低解析度，不然會看到圖突然變粗。
			if _is_crisp_here:
				Story.set_crisp(false)
			get_parent().queue_free()
	elif age >= FADE and not _is_crisp_here and _is_coarse():
		_is_crisp_here = true
		Story.set_crisp(true)
	modulate.a = minf(smoothstep(0.0, FADE, age), 1.0 - smoothstep(0.0, FADE, _gone))


## 夢裡是低解析度的像素，大圖要用螢幕的解析度畫。
func _is_coarse() -> bool:
	return get_window().content_scale_mode == Window.CONTENT_SCALE_MODE_VIEWPORT


func _dress() -> void:
	match scene:
		&"wake":
			_show(_main, "wake.jpg")
			_mid.paint = _paint_wake
			_light.paint = func(on: ComicSheet) -> void:
				# 剛熄的燈，芯還紅著，一下就暗了。
				var warm := 1.0 - smoothstep(0.6, 3.6, age)
				_halo_at(on, Vector2(943, 455), 74.0, Color(WARM, 0.55 * warm))
				_halo_at(on, Vector2(943, 468), 16.0, Color(1.0, 0.5, 0.2, 0.9 * warm))
		&"bus":
			_under.paint = _paint_street
			_show(_main, "bus_in.png")
			_mid.paint = func(on: ComicSheet) -> void: _paint_panes(on, BUS_PANES, 90)
			_light.paint = _paint_passing
		&"car":
			_under.paint = _paint_road
			_show(_main, "car_in.png")
		&"phone":
			_show(_main, "phone_off.jpg")
			var glow := _picture("phone_glow.jpg")
			_light.paint = func(on: ComicSheet) -> void:
				var power := ringing()
				on.draw_texture_rect(glow, Rect2(Vector2.ZERO, FULL), false, Color(1, 1, 1, power))
				_halo_at(on, Vector2(340, 600), 330.0, Color(COLD, 0.14 * power))
		&"crouch":
			_show(_main, "crouch.jpg")
			_light.paint = _paint_low_lamp
		&"sign":
			_show(_main, "sign.jpg")
			_mid.paint = _paint_fifth
			_front.paint = _paint_going


func _shine() -> float:
	return 1.0


## 手機現在多亮。響七下，然後再也不亮。
func ringing() -> float:
	var past := age - 0.9
	if past < 0.0 or past >= RING * RINGS:
		return 0.0
	var beat := fmod(past, RING)
	return smoothstep(0.0, 0.06, beat) * (1.0 - smoothstep(0.72, 0.9, beat)) \
		* (0.88 + 0.12 * sin(beat * 60.0))


# --- 怎麼動 ---------------------------------------------------------------


func _move() -> void:
	match scene:
		&"wake":
			var beat := _clock * 1.7
			_bend([
				[Vector2(360, 420), Vector2(210, 190), Vector2(0, -4.5 * sin(beat))],
				[Vector2(640, 340), Vector2(130, 110), Vector2(0.6, -2.6) * sin(beat - 0.6)],
				[Vector2(940, 140), Vector2(70, 80), Vector2(9.0 * sin(_clock * 0.9), 0)],
				[Vector2(945, 220), Vector2(50, 50), Vector2(5.0 * sin(_clock * 0.9 - 1.0), 0)],
			])
		&"bus":
			# 拉環跟著車晃，每一個慢一點點。
			var rows: Array = []
			for at: Vector2 in [
				Vector2(172, 108), Vector2(348, 180), Vector2(408, 206), Vector2(927, 210),
				Vector2(1068, 146), Vector2(1186, 104),
			]:
				var swing := sin(_clock * 2.6 - at.x * 0.002) * 7.0 + sin(_clock * 4.3) * 2.0
				rows.append([at, Vector2(42, 60), Vector2(swing, 0)])
			_bend(rows)
		&"car":
			var turn := sin(_clock * 1.1) * 2.4
			_bend([
				[Vector2(360, 560), Vector2(130, 150), Vector2(0, turn)],
				[Vector2(800, 560), Vector2(130, 150), Vector2(0, -turn)],
			])
		&"phone":
			var breath := sin(_clock * 1.5)
			var shake := ringing() * sin(_clock * 75.0)
			_bend([
				[Vector2(650, 430), Vector2(190, 170), Vector2(0, -4.0 * breath)],
				[Vector2(430, 380), Vector2(110, 100), Vector2(0, -1.6 * sin(_clock * 1.5 - 0.6))],
				[Vector2(334, 607), Vector2(210, 90), Vector2(1.7 * shake, 0)],
				[Vector2(236, 484), Vector2(44, 16), Vector2(0, 2.2 * shake)],
			])
		&"crouch":
			# 說話的時候頭低一點，手往前伸一點。
			var near := smoothstep(1.2, 2.6, age)
			var breath := sin(_clock * 1.6)
			_bend([
				[Vector2(520, 380), Vector2(150, 170), Vector2(0, -3.2 * breath)],
				[Vector2(480, 180), Vector2(100, 110), Vector2(-3.0, 6.0) * near
					+ Vector2(0, -2.0 * sin(_clock * 1.6 - 0.6))],
				[Vector2(515, 470), Vector2(70, 80), Vector2(-5.0, 9.0) * near],
			])
		&"sign":
			var way := _stroke()
			_bend([
				[Vector2(500, 500), Vector2(110, 110), way],
				[Vector2(600, 400), Vector2(180, 150), way * 0.7],
				[Vector2(830, 250), Vector2(130, 130), Vector2(3.0, -2.0) * sin(_clock * 2.0)],
			])


## 筆尖跟著第五格那兩劃走。
func _stroke() -> Vector2:
	var up := smoothstep(1.0, 1.4, age) * (1.0 - smoothstep(2.9, 3.5, age))
	var tip := FIFTH[1].lerp(FIFTH[3], smoothstep(1.5, 1.8, age))
	if age > 1.95:
		tip = FIFTH[0].lerp(FIFTH[2], smoothstep(2.1, 2.5, age))
	return (tip - Vector2(480, 550)) * 0.55 * up


# --- 畫 -------------------------------------------------------------------


## 只畫在玻璃裡的雨。
func _paint_panes(on: ComicSheet, panes: Array[PackedVector2Array], count: int) -> void:
	var way := Vector2(-0.16, 1.0).normalized()
	for index: int in count:
		var pane := panes[index % panes.size()]
		var near := luck(index, 1.0)
		var left := minf(pane[0].x, pane[3].x)
		var right := maxf(pane[1].x, pane[2].x)
		var part := fposmod(_clock * (0.8 + near) + luck(index, 2.0), 1.0)
		var at := Vector2(lerpf(left, right + 40.0, luck(index, 3.0)), lerpf(-60.0, 560.0, part))
		var line := PackedVector2Array([at, at + way * (24.0 + 44.0 * near)])
		var tint := Color(0.58, 0.72, 0.84, 0.16 + 0.36 * near)
		for piece: PackedVector2Array in Geometry2D.intersect_polyline_with_polygon(line, pane):
			on.draw_polyline(piece, tint, 1.0 + near, true)


func _paint_wake(on: ComicSheet) -> void:
	_paint_panes(on, PANES, 80)
	# 一縷一縷的煙往上散掉，越來越少。
	for index: int in 7:
		var part := fposmod(_clock * 0.22 + index / 7.0, 1.0)
		var fade := sin(part * PI) * (1.0 - smoothstep(3.5, 7.0, age))
		var at := Vector2(941 + sin(part * 7.0 + index) * 16.0 * part, 262 - part * 230.0)
		_halo_at(on, at, 12.0 + 32.0 * part, Color(0.62, 0.66, 0.76, 0.2 * fade))


## 車開走了：後窗外的一切往遠處縮小，那個人也是。
func _paint_street(on: ComicSheet) -> void:
	var part := clampf(age / 13.0, 0.0, 1.0)
	var size_now := lerpf(1.75, 1.0, 1.0 - pow(1.0 - part, 2.2))
	var jolt := Vector2(sin(_clock * 3.1) * 2.0, absf(sin(_clock * 8.3)) * 1.6)
	on.draw_set_transform_matrix(
		Transform2D(0.0, Vector2.ONE * size_now, 0.0, FAR + jolt) * Transform2D(0.0, -FAR)
	)
	on.draw_texture_rect(_picture("bus_out.jpg"), Rect2(Vector2.ZERO, FULL), false)
	on.draw_set_transform_matrix(Transform2D.IDENTITY)
	for index: int in 110:
		var near := luck(index, 1.0)
		var fall := fposmod(_clock * (0.9 + near) + luck(index, 2.0), 1.0)
		var at := Vector2(340.0 + luck(index, 3.0) * 700.0, 130.0 + fall * 400.0)
		# 車往前開，雨看起來往遠處斜。
		var way := (Vector2(0, 1) + (FAR - at) * 0.0011).normalized()
		var tint := Color(0.6, 0.74, 0.86, 0.12 + 0.34 * near)
		on.draw_line(at, at + way * (16.0 + 40.0 * near), tint, 0.8 + near, true)


## 路燈一盞一盞從車裡掃過去。
func _paint_passing(on: ComicSheet) -> void:
	var part := fposmod(_clock / 4.6, 1.0)
	var power := sin(part * PI) * 0.13
	_halo_at(on, Vector2(lerpf(1500.0, -160.0, part), 330), 430.0, Color(WARM, power))
	_halo_at(on, Vector2(692, 440), 300.0, Color(0.9, 0.16, 0.14, 0.07 + 0.02 * sin(_clock * 6.0)))


## 雨刷現在轉到哪裡。0 是圖上的樣子。
func _wiper() -> float:
	var beat := fmod(_clock, WIPE_EVERY)
	var up := sin(beat / WIPE * PI) if beat < WIPE else 0.0
	return lerpf(WIPE_LOW, WIPE_HIGH, up)


func _paint_road(on: ComicSheet) -> void:
	var all := Rect2(Vector2.ZERO, FULL)
	on.draw_texture_rect(_picture("car_out.jpg"), all, false)
	# 那一點光。一直覺得還很遠，其實越來越近。
	var near := smoothstep(3.0, 13.6, age)
	var spot := Vector2(637.0 + sin(_clock * 1.9) * (1.0 + 4.0 * near), 338.0 + near * 5.0)
	var beat := 0.82 + 0.18 * sin(_clock * 11.0) * sin(_clock * 4.7)
	_halo_at(on, spot, 34.0 + 110.0 * near, Color(1.0, 0.72, 0.36, (0.45 + 0.3 * near) * beat))
	_halo_at(on, spot, 8.0 + 20.0 * near, Color(1.0, 0.93, 0.76, 0.95 * beat))
	for step: int in 5:
		var low := Vector2(spot.x + sin(step * 2.3 + _clock * 3.0) * 5.0, 372.0 + step * 15.0)
		_halo_at(on, low, 10.0 + 14.0 * near, Color(1.0, 0.7, 0.36, 0.22 * near * beat))
	_paint_drops(on)
	for index: int in PIVOTS.size():
		var pivot := PIVOTS[index]
		on.draw_set_transform_matrix(Transform2D(_wiper(), pivot) * Transform2D(0.0, -pivot))
		on.draw_texture_rect(_picture("wiper_%d.png" % index), all, false)
	on.draw_set_transform_matrix(Transform2D.IDENTITY)


## 玻璃上的雨滴。雨刷掃過就沒了，再慢慢積起來。
func _paint_drops(on: ComicSheet) -> void:
	var beat := fmod(_clock, WIPE_EVERY)
	for index: int in 170:
		var pivot := PIVOTS[index % 2]
		var turn := lerpf(WIPE_LOW, WIPE_HIGH, luck(index, 1.0))
		var at := pivot + Vector2.from_angle(turn + WIPE_REST) * REACH * sqrt(luck(index, 2.0))
		var first := asin(luck(index, 1.0)) / PI * WIPE
		var dry := beat + WIPE_EVERY - (WIPE - first)
		if beat >= WIPE - first:
			dry = beat - (WIPE - first)
		elif beat >= first:
			dry = beat - first
		var wet := smoothstep(0.0, 0.25, dry - luck(index, 3.0) * 1.6)
		if wet <= 0.0:
			continue
		var big := 1.2 + 2.2 * luck(index, 4.0)
		if index % 6 == 0:
			var run := Vector2(-3, 26.0 * dry)
			on.draw_line(at, at + run, Color(0.5, 0.64, 0.76, 0.34 * wet), 1.6, true)
			at += run
		on.draw_circle(at, big, Color(0.36, 0.48, 0.6, 0.55 * wet), true, -1.0, true)
		on.draw_circle(at - Vector2.ONE * big * 0.3, big * 0.4, Color(0.86, 0.95, 1.0, wet))


func _paint_low_lamp(on: ComicSheet) -> void:
	var beat := 0.88 + 0.12 * sin(_clock * 8.3) * sin(_clock * 4.9)
	_halo_at(on, Vector2(276, 612), 330.0, Color(WARM, 0.2 * beat))
	_halo_at(on, Vector2(276, 616), 70.0, Color(WARM, 0.4 * beat))
	# 燈光裡慢慢飄的灰塵。
	for index: int in 26:
		var part := fposmod(_clock * 0.05 + luck(index, 1.0), 1.0)
		var at := Vector2(80.0 + luck(index, 2.0) * 430.0, 690.0 - part * 420.0)
		at.x += sin(_clock * 0.6 + index) * 14.0
		_halo_at(on, at, 3.5 + 3.0 * luck(index, 3.0), Color(WARM, 0.55 * sin(part * PI)))


## 第五格，和前面四格一樣打叉。
func _paint_fifth(on: ComicSheet) -> void:
	var edge := PackedVector2Array(FIFTH)
	edge.append(FIFTH[0])
	edge.append(FIFTH[1])
	on.draw_polyline(edge, INK, 1.3, true)
	var down := smoothstep(1.5, 1.8, age)
	if down > 0.0:
		var top := FIFTH[1] + Vector2(3, -7)
		on.draw_line(top, top.lerp(FIFTH[3] + Vector2(-2, 5), down), INK, 2.8, true)
	var across := smoothstep(2.1, 2.5, age)
	if across > 0.0:
		var start := FIFTH[0] + Vector2(1, 1)
		on.draw_line(start, start.lerp(FIFTH[2] + Vector2(3, 1), across), INK, 2.0, true)


## 袖子一片一片剝開、飛走；燈熄了，左邊先暗下來。
func _paint_going(on: ComicSheet) -> void:
	var pull := smoothstep(2.0, 4.6, age)
	for index: int in 46:
		var part := fposmod(_clock * (0.16 + 0.16 * luck(index, 1.0)) + luck(index, 2.0), 1.0)
		var at := Vector2(800.0 + luck(index, 3.0) * 170.0, 290.0 + luck(index, 4.0) * 120.0)
		at += Vector2(-90.0 - 150.0 * luck(index, 5.0), -250.0 * luck(index, 6.0) - 20.0) * part
		var big := (4.0 + 11.0 * luck(index, 7.0)) * sin(part * PI) * (0.6 + 0.8 * pull)
		var turn := _clock * (1.0 + 2.0 * luck(index, 8.0)) + index
		var chip := PackedVector2Array()
		for corner: int in 4:
			var way := Vector2.from_angle(turn + corner * TAU / 4.0)
			chip.append(at + way * big * (1.0 if corner % 2 == 0 else 0.4))
		var tint := Color(0.07, 0.06, 0.1) if index % 4 > 0 else Color(0.55, 0.38, 0.2)
		if big > 0.8:
			on.draw_colored_polygon(chip, tint)
	var dark := smoothstep(1.4, 5.0, age)
	var near := Color(DARK, 0.9 * dark)
	var far := Color(DARK, 0.25 * dark)
	on.draw_polygon(
		PackedVector2Array([Vector2.ZERO, Vector2(FULL.x, 0), FULL, Vector2(0, FULL.y)]),
		PackedColorArray([near, far, far, near])
	)
