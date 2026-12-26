class_name TdWard
extends TdDirector
## 第九晚：從 Ines 的眼睛看那一晚。先是那支手機，再來是走廊，最後是第一晚的你走過來。
## 走過來的動作是玩家第一晚自己打的，最後也照那時候的選擇。

enum Stage { PHONE, TALK, RUN, LATE, CALLING, COMING, STOP, WALK, WORD, ANSWER, DONE }

const COAT := preload("res://data/bosses/coat.tres")
const INES := preload("res://art/figures/ines.tres")
const HERO := preload("res://art/figures/hero.tres")
const CALLS := 7
## 響一通多久。後面越打越急。
const RING := 1.5
const RING_LAST := 0.7
const LINE_TIME := 3.6
const RUN_SPEED := 122.0
## 重播最後幾秒。
const REPLAY := 13.0
const PAPER := Color(0.92, 0.95, 1.0)
const BED := Vector2i(20, 12)
const START := Vector2i(5, 12)
const STAND := Vector2i(17, 12)
const BEHIND := Vector2i(20, 12)

var room: TdRoom
var stage := Stage.PHONE
var ines := TdVerdict.Guest.new()
var king: TdBossCoat
## 打了幾通。
var calls := 0
## 檢查自己填。
var is_scripted := false
var way := Vector2.ZERO

var _time := 0.0
var _clock := 0.0
var _ring_left := 0.0
var _lines: Array[StoryLines.Line] = []
var _words := ""
var _speaker := &""
var _tape: Array[TdTape.Beat] = []
var _phone := TdVerdict.Phone.new()
var _view := View.new()
var _was_spared := false


class View extends Control:
	var show: TdWard

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		show.paint(self)


func _init() -> void:
	process_physics_priority = 10


func _ready() -> void:
	coat = COAT
	Story.set_crisp(false)
	_was_spared = Story.fate_of(&"ines") == DreamRecord.Fate.RETURNED
	room = (load(Story.DREAM) as PackedScene).instantiate() as TdRoom
	room.director = self
	room.places = [&"hospital"]
	add_child(room)
	room.build_arena(TdOverture.SEED)
	king = room.boss as TdBossCoat
	king._enter(TdEnemy.State.APPROACH)
	king.is_locked = true
	king.least_health = 1.0
	king.visible = false
	king.add_child(_phone)
	room.exit_marker.visible = false
	get_tree().call_group(TdChaser.GROUP, &"queue_free")
	ines.radius = 8.0
	ines.map = room.map
	room.world.add_child(ines)
	ines.dress(INES, room.lights.figure_material(INES, true))
	ines.place(TdMap.cell_center(START))
	var him := room.player
	him.scripted = true
	him.is_hushed = true
	him.visible = false
	him.dress(HERO, room.lights.figure_material(HERO, true))
	_tape = TdTape.unpack(Story.tapes.get("ines", []), room.map.center)
	_tape = _tape.slice(maxi(_tape.size() - int(REPLAY * TdTape.RATE), 0))
	if _tape.is_empty():
		_tape = _old_tape()
	_lines = EndLines.ward()
	var layer := CanvasLayer.new()
	layer.layer = 3
	add_child(layer)
	_view.show = self
	_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_view)
	room._camera_at = camera_spot()


## 舊存檔沒有第一晚的紀錄，照平常的打法走過來。
func _old_tape() -> Array[TdTape.Beat]:
	var found: Array[TdTape.Beat] = []
	var from := TdMap.cell_center(TdOverture.FAR + Vector2i(3, 0))
	var to := TdMap.cell_center(STAND) - Vector2(38, 0)
	for index: int in int(9.0 * TdTape.RATE):
		var beat := TdTape.Beat.new()
		var part := minf(index / (4.0 * TdTape.RATE), 1.0)
		beat.ground = from.lerp(to, part)
		beat.aim = Vector2.RIGHT
		beat.action = "walk"
		beat.frame = int(index * 0.9) % HERO.count("walk")
		if part >= 1.0:
			var swing := index % 8
			beat.action = "attack_%d" % (int(index / 8.0) % 3 + 1)
			beat.frame = HERO.frame_at(beat.action, swing / 8.0)
			beat.has_struck = swing == 3
		found.append(beat)
	return found


func _physics_process(delta: float) -> void:
	if not is_scripted:
		var stick := Input.get_vector("move_left", "move_right", "move_up", "move_down")
		way = TdMap.to_ground(stick).normalized()
		if Input.is_action_just_pressed(&"interact") or Input.is_action_just_pressed(&"skill_1"):
			press()
	if not Feel.is_frozen():
		advance(delta)


## 打電話，或換下一句。
func press() -> void:
	if stage == Stage.PHONE and _ring_left <= 0.0 and _time > 1.0 and calls < CALLS:
		calls += 1
		_ring_left = _ring_time()
		Sounds.play(&"ring")
	elif stage in [Stage.TALK, Stage.WORD, Stage.ANSWER] and _time > 0.4:
		_time = maxf(_time, LINE_TIME)


func _ring_time() -> float:
	return lerpf(RING, RING_LAST, (calls - 1.0) / (CALLS - 1.0))


func _next(to: Stage) -> void:
	stage = to
	_time = 0.0


func _speak() -> void:
	var line: StoryLines.Line = _lines.pop_front()
	_words = line.text
	_speaker = line.who
	_time = 0.0


func advance(delta: float) -> void:
	_time += delta
	_clock += delta
	match stage:
		Stage.PHONE:
			_ring_left = maxf(_ring_left - delta, 0.0)
			if calls >= CALLS and _ring_left <= 0.0:
				_next(Stage.TALK)
				_speak()
		Stage.TALK:
			if _time >= LINE_TIME:
				if _lines.is_empty():
					_words = ""
					_next(Stage.RUN)
				else:
					_speak()
		Stage.RUN:
			_run(delta)
		Stage.LATE:
			ines.show_frame(_pose_of(ines, "weep", "idle"), minf(_time / 1.6, 1.0))
			if _time >= 3.4:
				_take_places()
				_next(Stage.CALLING)
		Stage.CALLING:
			_ines_waits()
			if _time >= 5.0:
				room.player.visible = true
				_next(Stage.COMING)
		Stage.COMING:
			_replay()
		_:
			_finish(delta)
	_shine()


## 新的動作圖還沒有的話，用原本的。
static func _pose_of(actor: TdActor, wanted: String, otherwise: String) -> String:
	return wanted if actor.sheet.actions.has(wanted) else otherwise


## 她用跑的。只能往前，燈還是先滅了。
func _run(delta: float) -> void:
	var gap := TdMap.cell_center(BED) - ines.ground
	var is_moving := way != Vector2.ZERO
	if is_moving:
		ines.aim = way
		ines.shift(way * RUN_SPEED * delta)
	# 不動也不會卡住：過一會兒她自己跑。
	elif _time > 6.0:
		ines.aim = gap.normalized()
		ines.shift(ines.aim * RUN_SPEED * 0.8 * delta)
		is_moving = true
	ines.show_frame("run" if is_moving and ines.sheet.actions.has("run") else
		"walk" if is_moving else "idle", _clock * 2.1)
	if gap.length() < 60.0 or _time > 16.0:
		_next(Stage.LATE)


## 之後的每一晚：大衣站在走廊，她躲在後面。
func _take_places() -> void:
	king.visible = true
	king.place(TdMap.cell_center(STAND))
	king.aim = Vector2(0, 1)
	ines.place(TdMap.cell_center(BEHIND))
	ines.aim = Vector2.LEFT


func _ines_waits() -> void:
	ines.show_frame("idle", _clock * 0.9)


## 第一晚的你。每一格照當時的位置和動作。
func _replay() -> void:
	_ines_waits()
	var him := room.player
	var index := int(_time * TdTape.RATE)
	king.aim = (him.ground - king.ground).normalized()
	if index >= _tape.size():
		him.show_frame("idle", 0.0)
		_next(Stage.STOP)
		return
	var beat := _tape[index]
	him.place(beat.ground)
	him.aim = beat.aim
	if him.sheet.actions.has(beat.action):
		var last := him.sheet.count(beat.action) - 1
		him.action = beat.action
		him.frame = mini(beat.frame, last)
		him.figure.region_rect = him.sheet.region(
			beat.action, him.frame, FigureSheet.direction_of(beat.aim)
		)
	if beat.has_struck and king.ground.distance_to(beat.ground) < 90.0 and _clock > 0.3:
		_clock = 0.0
		king.set_effect(&"white", 0.5)
		king._flash_left = TdActor.FLASH_TIME
		room.effects.hit(king.ground, beat.aim, false)


## 停下來之後，照第一晚的選擇，走到她面前。
func _finish(delta: float) -> void:
	var him := room.player
	match stage:
		Stage.STOP:
			_ines_waits()
			king.has_stopped = true
			var part := smoothstep(0.4, 1.6, _time)
			if _was_spared:
				king.grip = part
				him.glow = lerpf(1.0, 0.1, part)
			else:
				king.cower = part
				him.glow = lerpf(1.0, 1.7, part)
				king.modulate.a = 1.0 - smoothstep(1.6, 2.4, _time)
			if _time >= 2.4:
				_next(Stage.WALK)
		Stage.WALK:
			_ines_waits()
			him.glow = move_toward(him.glow, 0.8, delta * 0.6)
			if _was_spared and _time < 1.2:
				king.shift(Vector2(0, -46.0) * delta)
			var gap := ines.ground - him.ground
			him.aim = gap.normalized()
			if gap.length() <= 27.0 or _time > 7.0:
				StoryShot.play(self, &"crouch")
				_words = EndLines.FIRST_WORD
				_speaker = StoryLines.KEEPER
				_next(Stage.WORD)
				return
			him.place(him.ground + him.aim * 62.0 * delta)
			him.show_frame("walk", _clock * 1.6)
		Stage.WORD:
			_ines_waits()
			him.show_frame(_pose_of(him, "kneel", "down"),
				minf(_time / 0.9, 1.0) * (1.0 if him.sheet.actions.has("kneel") else 0.5))
			if _time >= LINE_TIME:
				# 第一晚就聽過的那句回答，現在才對得上是在回什麼。
				_words = StoryLines.REPLIES[&"ines"]
				_speaker = &"ines"
				_next(Stage.ANSWER)
		Stage.ANSWER:
			_ines_waits()
			if _time >= LINE_TIME + 1.4:
				_next(Stage.DONE)
				Story.phase = Story.Phase.SIGNING
				Story.save()
				Story.travel(Story.SHOP)


func _shine() -> void:
	var is_there := stage in [Stage.CALLING, Stage.COMING, Stage.STOP]
	var beat := fmod(_time if stage == Stage.CALLING else _clock, 1.6)
	king.pocket = 1.0 if is_there and (beat < 0.22 or absf(beat - 0.5) < 0.11) else 0.0
	_phone.light = king.pocket
	_phone.tuck_in(king.aim)
	_phone.visible = _phone.visible and is_there
	_phone.queue_redraw()


func camera_spot() -> Vector2:
	var at := ines.position + Vector2(0, -24)
	if stage in [Stage.CALLING, Stage.COMING, Stage.STOP, Stage.WALK]:
		at = at.lerp(king.position + Vector2(0, -40), 0.55)
	if stage == Stage.COMING:
		at = at.lerp(room.player.position, 0.3)
	return at


# --- 畫面 -----------------------------------------------------------------


func paint(on: Control) -> void:
	var dark := 0.0
	match stage:
		Stage.PHONE, Stage.TALK:
			dark = 1.0
		Stage.RUN:
			dark = 1.0 - smoothstep(0.0, 1.2, _time)
		Stage.LATE:
			dark = smoothstep(2.4, 3.2, _time)
		Stage.CALLING:
			dark = 1.0 - smoothstep(0.0, 1.0, _time)
		Stage.ANSWER:
			dark = smoothstep(LINE_TIME, LINE_TIME + 1.2, _time)
		Stage.DONE:
			dark = 1.0
	if stage > Stage.TALK:
		for top: float in [0.0, 334.0]:
			on.draw_rect(Rect2(0, top, 640, 26), Color(0.01, 0.01, 0.025))
	if dark > 0.0:
		on.draw_rect(Rect2(0, 0, 640, 360), Color(0.012, 0.014, 0.03, dark))
	match stage:
		Stage.PHONE:
			_draw_calls(on)
		Stage.TALK:
			_draw_line(on, 180.0)
		Stage.RUN:
			var pad := "左搖桿" if InputSetup.using_pad else "WASD"
			if _time < 4.0:
				_wide(on, 322.0, "%s　用跑的" % pad, HudArt.GOLD)
			# 呼叫鈴的燈在走廊盡頭，一閃一閃，越來越慢。
			if fmod(_time, 0.5 + _time * 0.05) < 0.22:
				_wide(on, 40.0, "呼叫鈴　七號床", Color(0.62, 0.9, 1.0), 15)
		Stage.LATE:
			_wide(on, 288.0, EndLines.TOO_LATE, Color(PAPER, minf(_time, 1.0)), 16)
		Stage.CALLING:
			_draw_incoming(on)
		Stage.WORD, Stage.ANSWER:
			_draw_line(on, 290.0)


func _wide(on: Control, y: float, text: String, tint: Color, font_size := 14) -> void:
	HudArt.say(on, Vector2(320.0 - HudArt.width_of(text, font_size) * 0.5, y), text, tint, font_size)


func _draw_line(on: Control, y: float) -> void:
	var shown := _words.left(floori(_time * 16.0))
	var is_me := _speaker == StoryLines.KEEPER
	var tint := HudArt.LIGHT if is_me else Color(1.0, 0.86, 0.72)
	if _speaker == StoryLines.NONE:
		tint = Color(0.8, 0.8, 0.9)
	var at := Vector2(320.0 - HudArt.width_of(_words, 17) * 0.5, y)
	HudArt.say(on, at, shown, tint, 17)


## 病人的手機。新的在上面，最底下那一通是他自己打的，只響到一半。
func _draw_calls(on: Control) -> void:
	var fade := smoothstep(0.2, 1.0, _time) if calls == 0 else 1.0
	var body := Rect2(214, 24, 212, 312)
	on.draw_rect(body.grow(6.0), Color(0.05, 0.06, 0.09, fade))
	on.draw_rect(body.grow(6.0), Color(0.26, 0.29, 0.38, fade), false, 1.0)
	on.draw_rect(body, Color(0.07, 0.1, 0.15, fade))
	on.draw_rect(Rect2(body.position, Vector2(212, 26)), Color(0.1, 0.15, 0.22, fade))
	var blue := Color(TdVerdict.PHONE, fade)
	HudArt.say(on, body.position + Vector2(12, 18), "通話紀錄", Color(PAPER, fade), 13)
	var hour := "0:%02d" % (14 + calls * 3)
	HudArt.say(on, body.position + Vector2(166, 18), hour, Color(PAPER, fade), 12)
	var first := body.position + Vector2(12, 50 + calls * 25)
	HudArt.say(on, first, "23:50", Color(PAPER, fade), 14)
	HudArt.say(on, first + Vector2(56, 0), "哥", Color(PAPER, fade), 14)
	HudArt.say(on, first + Vector2(92, 0), "響 %.1f 秒，被掛斷" % Story.held, blue, 12)
	on.draw_rect(Rect2(first + Vector2(-4, -18), Vector2(196, 1)), Color(PAPER, 0.25 * fade))
	var is_ringing := _ring_left > 0.0
	for index: int in calls:
		var at := first + Vector2(0, -(index + 1) * 25)
		var is_now := is_ringing and index == calls - 1
		var tint := PAPER if is_now else Color(PAPER, 0.6)
		HudArt.say(on, at, "0:%02d" % (17 + index * 3), tint, 13)
		HudArt.say(on, at + Vector2(56, 0), "哥", tint, 13)
		HudArt.say(on, at + Vector2(112, 0), "撥號中" if is_now else "響到底", tint, 12)
	if is_ringing:
		var beat := 1.0 - _ring_left / _ring_time()
		for ring: int in 3:
			var part := fposmod(beat * 2.0 + ring / 3.0, 1.0)
			on.draw_arc(Vector2(320, 304), 10.0 + part * 30.0, 0.0, TAU, 32,
				Color(TdVerdict.PHONE, 0.7 * (1.0 - part)), 1.5)
		on.draw_circle(Vector2(320, 304), 9.0, Color(0.3, 0.75, 0.6))
	elif calls < CALLS and _time > 1.0:
		var key := "B" if InputSetup.using_pad else "F"
		var words := "%s　%s" % [key, "打給他" if calls == 0 else "再打一次"]
		_wide(on, 308.0, words, Color(HudArt.GOLD, 0.7 + 0.3 * sin(_clock * 4.0)), 15)


## 大衣口袋裡的手機。螢幕上寫的是誰，這次看得清楚。
func _draw_incoming(on: Control) -> void:
	var fade := smoothstep(1.2, 1.8, _time) * (1.0 - smoothstep(4.3, 5.0, _time))
	if fade <= 0.0:
		return
	var is_lit := king.pocket > 0.0
	var box := Rect2(404, 92, 132, 82)
	on.draw_rect(box.grow(4.0), Color(0.04, 0.05, 0.08, fade))
	on.draw_rect(box, Color(0.16, 0.3, 0.42, fade) if is_lit else Color(0.05, 0.08, 0.12, fade))
	on.draw_rect(box.grow(4.0), Color(0.3, 0.34, 0.44, fade), false, 1.0)
	var tint := Color(PAPER, fade * (1.0 if is_lit else 0.62))
	HudArt.say(on, box.position + Vector2(42, 26), "來　電", tint, 14)
	HudArt.say(on, box.position + Vector2(54, 60), "哥", tint, 24)
