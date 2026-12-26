class_name Prologue
extends Control
## 開頭：一本會動的漫畫。那一晚演在紙上，格子整齊；心跳停的那一刻，紙整頁變黑，後面都是夢。
## 一格一格長出來，前面的留在頁上，看得到上一刻和這一刻。
## 關掉聲音也看得懂：電話、腳步寫成字，心跳畫成線。

enum Page { ROOM, CALLS, RUN, LINE, DREAM, EYES, COAT, YOU, DONE }

const VIEW := Vector2(640, 360)
const DARK := Color(0.015, 0.01, 0.025)
const PAPER := Color(0.77, 0.71, 0.6)
const NIGHT := Color(0.03, 0.022, 0.045)
const PULSE := Color(0.95, 0.36, 0.33)
const WARM := Color(1.0, 0.68, 0.3)
const ASH := Color(0.62, 0.55, 0.5, 0.5)
const S := ComicWords.Kind.SAY
const W := ComicWords.Kind.WEAK
const V := ComicWords.Kind.VOW
const H := ComicWords.Kind.SHOUT
const Q := ComicWords.Kind.WHISPER
const N := ComicWords.Kind.VOICE
## 每一頁停幾秒。
const LASTS: Dictionary[Page, float] = {
	Page.ROOM: 13.4, Page.CALLS: 13.0, Page.RUN: 14.2, Page.LINE: 7.2,
	Page.DREAM: 11.2, Page.EYES: 8.6, Page.COAT: 4.4, Page.YOU: 2.8,
}
## 哪一頁、第幾秒出現、畫什麼、外框四個角、鏡頭從哪裡到哪裡、花幾秒、從哪邊滑進來。
const PANELS: Array[Array] = [
	[Page.ROOM, 0.2, &"bed", [14, 12, 626, 12, 626, 214, 14, 214],
		Vector3(610, 250, 1130), Vector3(672, 270, 1344), 5.0, Vector2.ZERO],
	[Page.ROOM, 5.0, &"bed", [14, 223, 330, 223, 306, 348, 14, 348],
		Vector3(530, 620, 620), Vector3(560, 625, 540), 6.0, Vector2(-16, 0)],
	[Page.ROOM, 8.2, &"bed", [340, 223, 626, 223, 626, 348, 316, 348],
		Vector3(690, 230, 560), Vector3(700, 225, 490), 5.0, Vector2(16, 0)],
	[Page.RUN, 0.2, &"give", [14, 12, 200, 12, 188, 118, 14, 118],
		Vector3(545, 630, 420), Vector3(560, 630, 370), 5.0, Vector2(-16, 0)],
	[Page.RUN, 1.7, &"give", [210, 12, 452, 12, 440, 118, 198, 118],
		Vector3(604, 235, 530), Vector3(608, 232, 500), 6.0, Vector2(16, 0)],
	# 沒有人了，只剩雨和他的大衣。過了一陣子。
	[Page.RUN, 4.2, &"bed", [462, 12, 626, 12, 626, 118, 450, 118],
		Vector3(482, 350, 330), Vector3(490, 360, 300), 8.0, Vector2.ZERO],
	# 走廊：她在跑，格子越來越窄、越來越斜，離門越來越近。最後一格就是門。
	[Page.RUN, 5.4, &"hall", [14, 127, 224, 127, 206, 282, 14, 282],
		Vector3(672, 390, 1040), Vector3(672, 390, 960), 6.0, Vector2.ZERO],
	[Page.RUN, 8.1, &"hall", [234, 127, 336, 127, 306, 282, 216, 282],
		Vector3(672, 380, 520), Vector3(672, 380, 430), 0.8, Vector2(-22, 0)],
	[Page.RUN, 9.0, &"hall", [346, 127, 426, 127, 384, 282, 316, 282],
		Vector3(672, 376, 350), Vector3(672, 376, 285), 0.7, Vector2(-22, 0)],
	[Page.RUN, 9.7, &"hall", [436, 127, 496, 127, 442, 282, 394, 282],
		Vector3(672, 372, 240), Vector3(672, 372, 195), 0.6, Vector2(-22, 0)],
	[Page.RUN, 10.3, &"hall", [506, 127, 552, 127, 488, 282, 452, 282],
		Vector3(672, 370, 170), Vector3(672, 370, 140), 0.5, Vector2(-22, 0)],
	[Page.RUN, 11.5, &"hall", [562, 127, 626, 127, 626, 282, 498, 282],
		Vector3(672, 372, 132), Vector3(672, 372, 118), 2.5, Vector2.ZERO],
	[Page.DREAM, 0.3, &"door", [18, 92, 172, 92, 158, 346, 18, 346],
		Vector3(672, 390, 420), Vector3(676, 390, 380), 5.0, Vector2.ZERO],
	# 那個人的格子越來越大，像他越走越近。
	[Page.DREAM, 4.0, &"man", [188, 176, 258, 176, 248, 310, 178, 310],
		Vector3(664, 400, 372), Vector3(664, 400, 372), 4.0, Vector2.ZERO],
	[Page.DREAM, 4.9, &"man", [270, 104, 388, 104, 372, 332, 258, 332],
		Vector3(660, 388, 366), Vector3(660, 388, 360), 4.0, Vector2.ZERO],
	[Page.DREAM, 6.5, &"man", [400, 12, 626, 12, 626, 348, 384, 348],
		Vector3(668, 340, 428), Vector3(672, 332, 400), 4.4, Vector2.ZERO],
	[Page.EYES, 0.0, &"eyes", [0, 14, 640, 0, 640, 172, 0, 190],
		Vector3(672, 372, 1250), Vector3(672, 378, 1120), 6.0, Vector2.ZERO],
	[Page.EYES, 3.9, &"man", [14, 238, 196, 236, 186, 348, 14, 348],
		Vector3(480, 560, 540), Vector3(470, 566, 500), 3.0, Vector2(0, 14)],
	[Page.EYES, 5.0, &"stir", [206, 236, 392, 234, 376, 348, 196, 348],
		Vector3(400, 590, 330), Vector3(395, 580, 290), 3.0, Vector2(0, 14)],
	[Page.EYES, 6.2, &"rise", [402, 234, 626, 232, 626, 348, 386, 348],
		Vector3(560, 420, 1100), Vector3(556, 416, 1040), 2.4, Vector2(0, 14)],
	[Page.COAT, 0.0, &"coat", [0, 0, 640, 0, 640, 360, 0, 360],
		Vector3(672, 378, 1200), Vector3(672, 378, 1330), 2.7, Vector2.ZERO],
]
## 哪一頁、第幾秒開始說、StoryLines.PROLOGUE 的哪一句、怎麼說、框的中心、尾巴指哪裡、字多大。
## 說出來的話留在頁上，翻頁才走。
const SAYS: Array[Array] = [
	[Page.ROOM, 0.7, &"who", ComicWords.Kind.SLIP, Vector2(74, 27), Vector2.ZERO, 12],
	[Page.ROOM, 2.0, &"hung", S, Vector2(222, 60), Vector2(350, 113), 15],
	[Page.ROOM, 4.0, &"thanks", W, Vector2(74, 116), Vector2(22, 194), 13],
	[Page.ROOM, 5.6, &"ask", W, Vector2(112, 241), Vector2(15, 256), 13],
	[Page.ROOM, 8.9, &"yes", S, Vector2(364, 282), Vector2.ZERO, 14],
	[Page.ROOM, 10.0, &"sit", S, Vector2(400, 308), Vector2(484, 322), 15],
	[Page.CALLS, 7.4, &"nobody", S, Vector2(262, 70), Vector2(398, 120), 15],
	[Page.CALLS, 9.6, &"fine", W, Vector2(66, 174), Vector2(8, 218), 13],
	[Page.CALLS, 10.7, &"enough", W, Vector2(96, 197), Vector2.ZERO, 13],
	[Page.RUN, 2.0, &"bell", S, Vector2(262, 37), Vector2.ZERO, 14],
	[Page.RUN, 3.0, &"vow", V, Vector2(280, 74), Vector2(380, 84), 21],
	[Page.LINE, 1.1, &"ran", N, Vector2(320, 118), Vector2.ZERO, 17],
	[Page.LINE, 2.7, &"late", N, Vector2(320, 236), Vector2.ZERO, 25],
	[Page.DREAM, 0.5, &"since", N, Vector2(61, 32), Vector2.ZERO, 16],
	[Page.DREAM, 1.5, &"dream", N, Vector2(114, 58), Vector2.ZERO, 16],
	[Page.DREAM, 5.3, &"again", Q, Vector2(284, 72), Vector2.ZERO, 16],
	# 他開口了，但是她不敢聽，玩家也看不到。第九晚才知道他說什麼。
	[Page.DREAM, 7.9, &"blot", ComicWords.Kind.BLOT, Vector2(428, 40), Vector2(492, 72), 15],
	[Page.EYES, 0.9, &"stop", H, Vector2(196, 190), Vector2.ZERO, 34],
	[Page.EYES, 2.9, &"deaf", Q, Vector2(520, 203), Vector2.ZERO, 16],
	[Page.YOU, 0.3, &"you", N, Vector2(320, 180), Vector2.ZERO, 24],
]
## 七通電話，越打越急。
const CALLS: Array[float] = [0.4, 1.7, 2.8, 3.7, 4.5, 5.2, 5.9]
## 同一個畫面直切成七條，這是每條線的上、下兩端。每打一通多一條，從兩邊往她的臉收。
const CUTS: Array[Vector2] = [
	Vector2(0, 0), Vector2(92, 80), Vector2(176, 190), Vector2(268, 252), Vector2(356, 344),
	Vector2(482, 498), Vector2(562, 550), Vector2(640, 640),
]
const ORDER: Array[int] = [0, 6, 1, 5, 2, 3, 4]
## 打完了，七條合回同一刻。
const JOIN := 8.8
## 走廊的燈：鈴響、紅燈閃，心跳停了就一直亮著。
const BELL := 6.2
const ALARM := 0.9
## 心跳的線從左跑到右，和她一起跑。後面是每一下跳在第幾秒、多高。
const SWEEP := Vector2(6.6, 12.0)
const BEATS: Array[Vector2] = [
	Vector2(7.0, 1.0), Vector2(7.75, 1.0), Vector2(8.6, 0.9), Vector2(9.55, 0.7), Vector2(10.4, 0.4),
]
const FLAT := 11.1
const STEPS: Array[float] = [8.15, 8.5, 8.8, 9.05, 9.3, 9.53, 9.75, 9.95, 10.35, 10.6, 10.85]
## 那個人的三步。
const COMES: Array[float] = [4.0, 4.9, 6.5]
## 長音在第幾秒斷掉。
const CUT := 5.9
const TURN := 0.42
## 按住這麼久才跳過，手滑不算。
const SKIP := 0.8

var page := Page.ROOM
## 切到別的視窗就停住，只播一次的劇情才不會漏看。檢查時好幾個視窗一起開，要關掉。
var waits_for_focus := true
## 檢查自己填，不讀鍵盤。
var is_scripted := false
var is_held := false
var skipped := 0.0

var _time := 0.0
var _clock := 0.0
var _hint := 5.0
var _is_away := false
## 上一頁的最後一格，翻頁時推出去。
var _last: Texture2D
var _done: Dictionary[StringName, bool] = {}
var _panels: Array[ComicPanel] = []
var _due: Array[Array] = []
var _stage := Node2D.new()
var _sheet := ComicSheet.new()
var _frames := Node2D.new()
var _words := ComicSheet.new()
var _top := ComicSheet.new()


func _ready() -> void:
	Story.set_crisp(true)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	# 專案預設是像素風的取樣，斜的字會有鋸齒。
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	RenderingServer.set_default_clear_color(DARK)
	add_child(_stage)
	_sheet.paint = _paint_sheet
	_words.paint = _paint_words
	_top.paint = _paint_top
	_stage.add_child(_sheet)
	_stage.add_child(_frames)
	_stage.add_child(_words)
	add_child(_top)
	_enter(Page.ROOM)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_is_away = true
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_is_away = false


func _process(delta: float) -> void:
	if _is_away and waits_for_focus and not Story.is_filming:
		return
	if not is_scripted:
		is_held = _is_pressing()
	advance(delta)


func _input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo():
		_hint = 3.0


func _is_pressing() -> bool:
	for action: StringName in [&"interact", &"dodge", &"cancel"]:
		if Input.is_action_pressed(action):
			return true
	return Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)


func advance(delta: float) -> void:
	if page == Page.DONE:
		return
	_time += delta
	_clock += delta
	_hint = maxf(_hint - delta, 0.0)
	skipped = skipped + delta if is_held else 0.0
	if skipped >= SKIP:
		_leave()
		return
	if _time >= LASTS[page]:
		if page == Page.YOU:
			_leave()
			return
		_enter((page + 1) as Page)
	while not _due.is_empty() and _time >= (_due[0][1] as float):
		_open(_due.pop_front() as Array)
	_play()
	for panel: ComicPanel in _panels:
		panel.tick(delta, _clock)
	for sheet: ComicSheet in [_sheet, _words, _top]:
		sheet.queue_redraw()


func _leave() -> void:
	page = Page.DONE
	_stage.visible = false
	Sounds.hush(&"monitor_flat")
	_top.queue_redraw()
	# 先讓黑的畫出來再換場景，不然載入時會停在最後一格。
	for index: int in 2:
		await get_tree().process_frame
	Story.travel(Story.OVERTURE)


func calls() -> int:
	var made := 0
	for at: float in CALLS:
		made += int(page == Page.CALLS and _time >= at)
	return made


# --- 翻頁和格子 -----------------------------------------------------------


func _enter(to: Page) -> void:
	_last = null
	if to in [Page.CALLS, Page.RUN]:
		var seen := get_viewport().get_texture().get_image()
		if seen != null and not seen.is_empty():
			_last = ImageTexture.create_from_image(seen)
			Sounds.play(&"ui_page", 0.8)
	page = to
	_time = 0.0
	_done.clear()
	for panel: ComicPanel in _panels:
		panel.queue_free()
	_panels.clear()
	_due = PANELS.filter(func(row: Array) -> bool: return row[0] as Page == to)
	Sounds.set_dreaming(to >= Page.DREAM)
	var air := &"air_rain" if to <= Page.CALLS else &"air_hospital"
	if to in [Page.LINE, Page.YOU]:
		air = &""
	Sounds.scene(air, &"song_dark" if to >= Page.DREAM else &"", to == Page.EYES)


func _open(row: Array) -> void:
	var spots := row[3] as Array
	var shape := PackedVector2Array()
	for index: int in 4:
		shape.append(Vector2(spots[index * 2] as float, spots[index * 2 + 1] as float))
	if page == Page.DREAM or (page == Page.EYES and _time > 1.0):
		shape = _torn(shape, _panels.size())
	var panel := _add(row[2] as StringName, shape, row[4] as Vector3, row[5] as Vector3)
	panel.pace = row[6] as float
	panel.slide = row[7] as Vector2
	if panel.scene == &"man" and page == Page.DREAM:
		panel.gait = [-1.0, 0.9, -0.35][_panels.size() - 2]
	if page >= Page.DREAM:
		panel.rim = ASH if page != Page.COAT else Color.TRANSPARENT


func _add(scene: StringName, shape: PackedVector2Array, from: Vector3, to: Vector3) -> ComicPanel:
	var panel := ComicPanel.new()
	panel.scene = scene
	panel.shape = shape
	panel.from = from
	panel.to = to
	_frames.add_child(panel)
	_panels.append(panel)
	return panel


## 夢裡的格子邊是撕的，不是用尺畫的。
func _torn(shape: PackedVector2Array, salt: int) -> PackedVector2Array:
	var rough := PackedVector2Array()
	for index: int in shape.size():
		var at := shape[index]
		var next := shape[(index + 1) % shape.size()]
		var side := (next - at).normalized().orthogonal()
		var count := maxi(int(at.distance_to(next) / 9.0), 1)
		for step: int in count:
			var off := ComicPanel.luck(step + index * 40, salt + 1.0) * 2.0 - 1.0
			rough.append(at.lerp(next, float(step) / count) + side * off * 1.5 * float(step > 0))
	return rough


## 這一頁裡只放一次的聲音。
func _once(title: StringName, at: float, sound: StringName, pitch := 1.0) -> void:
	if _time >= at and not _done.has(title):
		_done[title] = true
		Sounds.play(sound, pitch)


# --- 每一頁怎麼演 ---------------------------------------------------------


func _play() -> void:
	_stage.position = Vector2.ZERO
	match page:
		Page.ROOM:
			_once(&"hand", 5.0, &"place")
		Page.CALLS:
			_play_calls()
		Page.RUN:
			_play_run()
		Page.LINE:
			if _time >= CUT and not _done.has(&"cut"):
				_done[&"cut"] = true
				Sounds.hush(&"monitor_flat")
		Page.DREAM:
			_once(&"open", 1.3, &"door", 0.8)
			for index: int in 3:
				_once(StringName("near%d" % index), COMES[index], &"king_step", 0.8 - index * 0.06)
			_once(&"blot", 7.9, &"whisper", 0.7)
			_shake(COMES[2], 2.5)
		Page.EYES:
			_once(&"stop", 0.9, &"king_sweep", 0.7)
			_shake(0.9, 5.0)
			_once(&"stir", 5.3, &"shadow_open", 0.6)
			_once(&"rise", 6.2, &"shadow_open", 0.8)
		Page.COAT:
			_once(&"slam", 0.0, &"king_slam", 0.7)
			_shake(0.0, 7.0)
			_once(&"dive", 2.3, &"king_rush", 0.6)


func _shake(at: float, power: float) -> void:
	var since := _time - at
	if since < 0.0 or since > 0.6:
		return
	var left := power * exp(-since * 8.0)
	_stage.position = Vector2(sin(_clock * 71.0), cos(_clock * 59.0)) * left


## 切開的每一條各自高高低低，是不同的時刻；沒關係那句之前，合回同一刻。
func _play_calls() -> void:
	var join := smoothstep(JOIN, JOIN + 0.8, _time)
	for index: int in calls():
		if index >= _panels.size():
			# 沒人接就按掉重打。
			Sounds.hush(&"dial_tone")
			Sounds.play(&"dial_tone")
			var fresh := _add(&"phone", _strip(ORDER[index], 0.0), Vector3.ZERO, Vector3.ZERO)
			fresh.slide = Vector2(0, -26 if index % 2 == 0 else 26)
	for index: int in _panels.size():
		var panel := _panels[index]
		var shape := _strip(ORDER[index], join)
		panel.shape = shape
		var fit := ComicPanel.FULL.x / VIEW.x / lerpf(1.07, 1.0, join)
		var center := panel.box().get_center()
		center.y += (9.0 if ORDER[index] % 2 == 0 else -9.0) * (1.0 - join)
		var at := ComicPanel.FULL * 0.5 + (center - VIEW * 0.5) * fit
		panel.from = Vector3(at.x, at.y, panel.box().size.x * fit)
		panel.to = panel.from
		panel.rim.a = 1.0 - join
		var since := _time - CALLS[index]
		panel.flash = exp(-since * 4.0)
		# 打過的暗下去，最後一條是她的臉，不暗。
		var old := smoothstep(0.7, 1.5, since) * float(index < 6)
		panel.dim = 0.5 * old * (1.0 - join)


func _strip(index: int, join: float) -> PackedVector2Array:
	var gap := 3.0 * (1.0 - join)
	var rim := 12.0 * (1.0 - join)
	var left := CUTS[index]
	var right := CUTS[index + 1]
	var first := rim if index == 0 else gap
	var last := rim if index == 6 else gap
	return PackedVector2Array([
		Vector2(left.x + first, rim), Vector2(right.x - last, rim),
		Vector2(right.y - last, VIEW.y - rim), Vector2(left.y + first, VIEW.y - rim),
	])


func _play_run() -> void:
	var beat := smoothstep(-0.35, 0.55, sin((_time - BELL) * TAU * ALARM + 0.4))
	var red := (0.6 + 1.0 * beat) * smoothstep(BELL, BELL + 0.12, _time)
	red = maxf(red, 1.5 * smoothstep(FLAT, FLAT + 0.5, _time))
	for index: int in _panels.size():
		var panel := _panels[index]
		panel.red = red
		# 前面跑過的留著，但是暗一點。上面那句「我馬上到」一直留到最後。
		var old := 0.0
		if index >= 3 and index < _panels.size() - 1:
			old = 0.15
		var out := smoothstep(12.5, 13.6, _time)
		if index < 3:
			old = 0.45 * smoothstep(BELL, BELL + 0.8, _time)
			if index == 2:
				old = maxf(old, 0.55 * smoothstep(4.5, 5.6, _time))
		elif index == _panels.size() - 1:
			out = smoothstep(13.0, 13.9, _time)
		panel.dim = move_toward(panel.dim, maxf(old, out), 0.08)
		panel.rim = ComicPanel.rim_of(_night())
	for index: int in 5:
		_once(StringName("bell%d" % index), BELL + index / ALARM, &"alarm_ring", 0.9)
	for index: int in STEPS.size():
		_once(StringName("run%d" % index), STEPS[index], &"step", 1.1)
	for index: int in BEATS.size():
		_once(StringName("beat%d" % index), BEATS[index].x, &"monitor_beat")
	_once(&"flat", FLAT, &"monitor_flat")


## 紙有多黑。心跳停了，整頁沉下去。
func _night() -> float:
	if page < Page.RUN:
		return 0.0
	return smoothstep(FLAT, FLAT + 1.2, _time) if page == Page.RUN else 1.0


# --- 畫 -------------------------------------------------------------------


func _paint_sheet(on: ComicSheet) -> void:
	var night := _night()
	on.draw_rect(Rect2(-20, -20, 680, 400), PAPER.lerp(NIGHT, night))
	# 紙的纖維和四邊的舊。
	for index: int in 170:
		var at := Vector2(ComicPanel.luck(index, 1.0), ComicPanel.luck(index, 2.0)) * VIEW
		var way := Vector2.from_angle(ComicPanel.luck(index, 3.0) * TAU)
		way *= 1.5 + 3.5 * ComicPanel.luck(index, 4.0)
		var tint := Color(0.3, 0.2, 0.12, 0.16 * (1.0 - night))
		on.draw_line(at, at + way, tint, 0.5, true)
	var edge := Color(0.24, 0.13, 0.07, 0.42 * (1.0 - night))
	var none := Color(edge, 0.0)
	for side: Array in [
		[Vector2(0, 0), Vector2(640, 0), Vector2(0, 26)],
		[Vector2(0, 360), Vector2(640, 360), Vector2(0, -26)],
		[Vector2(0, 0), Vector2(0, 360), Vector2(34, 0)],
		[Vector2(640, 0), Vector2(640, 360), Vector2(-34, 0)],
	]:
		var a := side[0] as Vector2
		var b := side[1] as Vector2
		var inward := side[2] as Vector2
		on.draw_polygon(
			PackedVector2Array([a, b, b + inward, a + inward]),
			PackedColorArray([edge, edge, none, none])
		)
	if page == Page.DREAM:
		_paint_spill(on)


## 門一開，光照到格子外面，照到他等一下要走過來的地方。
func _paint_spill(on: ComicSheet) -> void:
	if _panels.is_empty():
		return
	var part := _panels[0].opened()
	var beat := 0.9 + 0.1 * sin(_clock * 9.0) * sin(_clock * 5.3)
	var lit := Color(WARM, 0.34 * part * beat)
	var none := Color(WARM, 0.0)
	var far := 130.0 + 500.0 * part
	# 上緣慢慢淡掉，不然像一塊貼上去的紙。
	on.draw_polygon(
		PackedVector2Array([Vector2(24, 262), Vector2(far, 300), Vector2(far, 330), Vector2(24, 316)]),
		PackedColorArray([none, none, none, lit])
	)
	on.draw_polygon(
		PackedVector2Array([Vector2(24, 316), Vector2(far, 330), Vector2(far, 360), Vector2(24, 338)]),
		PackedColorArray([lit, none, none, none])
	)


func _paint_words(on: ComicSheet) -> void:
	match page:
		Page.CALLS:
			_paint_rings(on)
		Page.RUN:
			_paint_run(on)
		Page.LINE:
			_paint_line(on)
		Page.DREAM:
			var spots: Array[Vector2] = [Vector2(214, 326), Vector2(350, 312), Vector2(584, 314)]
			for index: int in 3:
				ComicWords.boom(
					on, StoryLines.COMIC_SOUNDS[&"step"], spots[index], 14 + index * 11, -0.12,
					_time - COMES[index], ComicWords.LIGHT, ComicWords.INK
				)
		Page.EYES:
			var power := 0.8 * exp(-maxf(_time - 0.9, 0.0) * 0.8) * float(_time >= 0.9)
			if power > 0.05:
				ComicWords.rush(on, Vector2(320, 100), 185.0, Color(ComicWords.INK, power), _clock)
		Page.COAT:
			var fast := smoothstep(2.4, 3.4, _time)
			var tint := Color(0.66, 0.58, 0.9, 0.5 * fast)
			ComicWords.rush(on, Vector2(320, 120), lerpf(420.0, 150.0, fast), tint, _clock)
	for row: Array in SAYS:
		if row[0] as Page != page:
			continue
		var kind := row[3] as ComicWords.Kind
		var age := _time - (row[1] as float)
		if page == Page.LINE and _time > CUT + 0.5:
			continue
		var text := StoryLines.PROLOGUE[row[2]]
		ComicWords.say(
			on, text, kind, row[4] as Vector2, row[5] as Vector2, row[6] as int, age, _clock
		)


func _paint_rings(on: ComicSheet) -> void:
	# 她開口之前就安靜了。
	var gone := smoothstep(7.0, 7.6, _time)
	if gone >= 1.0:
		return
	for index: int in calls():
		var middle := (CUTS[ORDER[index]] + CUTS[ORDER[index] + 1]) * 0.5
		var at := Vector2(lerpf(middle.x, middle.y, 0.12), 40.0)
		var length := 120.0 - index * 14.0
		if index == 6:
			# 這一格是她的臉，字讓到旁邊。
			at = Vector2(376, 36)
		# 一次比一次早掛斷。
		ComicWords.ring(
			on, StoryLines.COMIC_SOUNDS[&"ring"], at, length, _time - CALLS[index], _clock, 1.0 - gone
		)


## 心跳的線畫到 to 為止。線下面墊一條暗的，在紙上、在黑裡都看得到。
func _paint_pulse(on: ComicSheet, area: Rect2, to: float, tint: Color) -> void:
	var points := PackedVector2Array()
	var x := area.position.x
	while x <= minf(to, area.end.x):
		var now := remap(x, 14.0, 626.0, SWEEP.x, SWEEP.y)
		points.append(Vector2(x, area.get_center().y - 19.0 * _wave(now)))
		x += 1.0
	if points.size() < 2:
		return
	on.draw_polyline(points, Color(tint, 0.22 * tint.a), 6.0, true)
	on.draw_polyline(points, tint, 1.8, true)
	if to < area.end.x:
		on.draw_circle(points[-1], 3.2, Color(1, 0.86, 0.82, tint.a), true, -1.0, true)


## 一下心跳的形狀：小坡、尖上去、沉下去、回平。
func _wave(now: float) -> float:
	for beat: Vector2 in BEATS:
		var at := now - beat.x
		if at > -0.14 and at < 0.16:
			var shape := PackedVector2Array([
				Vector2(-0.14, 0), Vector2(-0.09, 0.14), Vector2(-0.05, -0.12), Vector2(0, 1.0),
				Vector2(0.05, -0.5), Vector2(0.1, 0.08), Vector2(0.16, 0),
			])
			for index: int in shape.size() - 1:
				if at <= shape[index + 1].x:
					return beat.y * remap(
						at, shape[index].x, shape[index + 1].x, shape[index].y, shape[index + 1].y
					)
	return 0.0


func _paint_run(on: ComicSheet) -> void:
	var into := smoothstep(SWEEP.x - 0.5, SWEEP.x - 0.2, _time)
	var strip := Rect2(14, 292, 612, 56)
	if into > 0.0:
		var out := 1.0 - _night()
		on.draw_rect(strip, Color(DARK, into))
		on.draw_rect(strip, Color(ComicPanel.rim_of(0.0), into * out), false, 1.8, true)
		_paint_pulse(on, strip, remap(_time, SWEEP.x, SWEEP.y, 14.0, 626.0), Color(PULSE, into))
	ComicWords.boom(
		on, StoryLines.COMIC_SOUNDS[&"bell"], Vector2(66, 164), 38, -0.14, _time - BELL,
		Color(ComicWords.LIGHT, 1.0 - smoothstep(FLAT, FLAT + 0.8, _time)),
		Color(ComicWords.INK, 1.0 - smoothstep(FLAT, FLAT + 0.5, _time))
	)
	# 腳步寫在格子裡，越來越密。
	var spots: Array[Vector2] = [
		Vector2(240, 262), Vector2(272, 268), Vector2(334, 258), Vector2(362, 268), Vector2(408, 262),
		Vector2(426, 270), Vector2(468, 266),
	]
	for index: int in spots.size():
		var at := STEPS[index + (0 if index < 2 else 1 if index < 4 else 2)]
		var tint := Color(ComicWords.LIGHT, 1.0 - smoothstep(FLAT, FLAT + 0.4, _time))
		ComicWords.boom(
			on, StoryLines.COMIC_SOUNDS[&"step"], spots[index], 17, -0.2, _time - at, tint,
			Color(ComicWords.INK, tint.a)
		)


## 只剩那條線。它移到正中間，長音斷掉時，線也從兩頭收成一點。
func _paint_line(on: ComicSheet) -> void:
	var move := smoothstep(0.0, 1.0, _time)
	var y := lerpf(320.0, 180.0, move)
	var shut := smoothstep(CUT, CUT + 0.22, _time)
	if shut >= 1.0:
		return
	var tint := PULSE.lerp(Color(1.0, 0.9, 0.86), smoothstep(0.5, 3.0, _time))
	var from := lerpf(lerpf(14.0, -4.0, move), 320.0, shut)
	var to := lerpf(lerpf(626.0, 644.0, move), 320.0, shut)
	on.draw_line(Vector2(from, y), Vector2(to, y), Color(tint, 0.2), 7.0, true)
	on.draw_line(Vector2(from, y), Vector2(to, y), tint, 1.8, true)


func _paint_top(on: ComicSheet) -> void:
	if page == Page.DONE:
		on.draw_rect(Rect2(Vector2.ZERO, VIEW), DARK)
		return
	if _last != null and _time < TURN:
		var part := _time / TURN
		part = part * part * (3.0 - 2.0 * part)
		on.draw_texture_rect(_last, Rect2(Vector2(-680.0 * part, 0), VIEW), false)
		var edge := 640.0 - 680.0 * part
		var dark := Color(DARK, 0.5 * (1.0 - part))
		on.draw_polygon(
			PackedVector2Array([
				Vector2(edge, 0), Vector2(edge + 30, 0), Vector2(edge + 30, 360), Vector2(edge, 360)
			]),
			PackedColorArray([dark, Color(DARK, 0), Color(DARK, 0), dark])
		)
	var shade := 0.0
	if page == Page.ROOM:
		shade = 1.0 - smoothstep(0.0, 0.9, _time)
	elif page == Page.COAT:
		shade = smoothstep(3.7, 4.1, _time)
	elif page == Page.DREAM:
		shade = smoothstep(LASTS[page] - 0.25, LASTS[page], _time)
	elif page == Page.YOU:
		shade = smoothstep(LASTS[page] - 0.3, LASTS[page], _time)
	if shade > 0.0:
		on.draw_rect(Rect2(Vector2.ZERO, VIEW), Color(DARK, shade))
	if _hint > 0.0 or skipped > 0.0:
		var tint := Color(HudArt.TEXT, 0.9 if skipped > 0.0 else 0.8 * minf(_hint, 1.0))
		HudArt.say(on, Vector2(536, 30), "按住 %s　跳過" % ShopView.confirm_name(), tint, 11)
		on.draw_rect(Rect2(536, 35, 74.0 * minf(skipped / SKIP, 1.0), 2), HudArt.GOLD)
