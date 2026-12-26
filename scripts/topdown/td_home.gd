class_name TdHome
extends TdDirector
## 第十晚：走回哥哥家的路。沒有敵人，路上經過每一位客人，盡頭是門口亮著的燈。
## 進了屋裡先停在 23:50，看哥哥讓電話響了多久，然後才是那支響個不停的電話。

enum Stage { ROAD, CLOCK, HUNG_UP, FIGHT }

## 走多近才會說話。
const HEAR := 92.0
const LINE_TIME := 3.6
const NEEDED := 23.4
## 23 秒裡響幾聲。
const RINGS := 7
const WARM := Color(1.0, 0.76, 0.42)
const BROTHER := &"brother"

var room: TdRoom
var stage := Stage.ROAD
var is_held := false
var is_scripted := false
var held := 0.0
## 路上看得到的人。
var people: Dictionary[StringName, TdVerdict.Guest] = {}

var _token := -1
var _time := 0.0
var _clock := 0.0
var _has_begun := false
var _met: Array[StringName] = []
var _talking := &""
var _talk_left := 0.0
var _him: TdVerdict.Guest
var _view := View.new()
var _beat := -1


class View extends Control:
	var show: TdHome

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		show.paint(self)


static func create(host: TdRoom) -> TdHome:
	var home := TdHome.new()
	home.room = host
	return home


func _ready() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 3
	add_child(layer)
	_view.show = self
	_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_view)


func _physics_process(delta: float) -> void:
	if room.is_building:
		return
	if not is_scripted:
		is_held = Input.is_action_pressed(&"skill_1") or Input.is_action_pressed(&"interact")
	advance(delta)


func advance(delta: float) -> void:
	if _token != room._build_token:
		_token = room._build_token
		if room.is_arena and room.job.is_home:
			stage = Stage.FIGHT
			_time = 0.0
		elif room.is_arena:
			_stop_clock()
		else:
			_line_the_road()
	_time += delta
	_clock += delta
	match stage:
		Stage.ROAD:
			_pass_by(delta)
		Stage.CLOCK:
			_hold(delta)
		Stage.HUNG_UP:
			_him.show_frame(_pose("idle"), _clock * 0.5)
			if _time >= 5.6:
				_begin_fight()


# --- 路上 -----------------------------------------------------------------


func _line_the_road() -> void:
	stage = Stage.ROAD
	people.clear()
	_met.clear()
	for foe: TdEnemy in room.enemies():
		foe.queue_free()
	room.exit_marker.is_open = true
	for who: StringName in Commission.MAINS:
		if who == BROTHER or not room.map.centers.has(who):
			continue
		var fate := Story.fate_of(who)
		var at := _free_spot(TdMap.cell_center(room.map.centers[who]))
		if remembers(who):
			people[who] = _stand(who, at)
		if remembers(who) or fate == DreamRecord.Fate.KEPT:
			room.lights.add(DreamLamp.create(at + Vector2(20, 20), 46.0, 170.0, WARM, 1.7))
		else:
			_darken(at)


## 放下燈的人才記得。烙印之後才還的，他已經忘了。
static func remembers(who: StringName) -> bool:
	return Story.records.any(func(one: DreamRecord) -> bool:
		return one.client_id == who and one.fate == DreamRecord.Fate.RETURNED and not one.is_left)


## 忘掉的那一段全黑：原本的路燈和窗戶都不亮。
func _darken(at: Vector2) -> void:
	for lamp: DreamLamp in room.lights._lamps:
		if lamp.ground.distance_to(at) < 260.0:
			lamp.energy = 0.0
			if lamp.glow != null:
				lamp.glow.visible = false


## 離那一點最近、站得下人的地方。
func _free_spot(at: Vector2) -> Vector2:
	for far: int in 7:
		for turn: int in 8:
			var spot := at + Vector2.from_angle(turn * PI * 0.25) * far * 16.0
			if room.map.fits(spot, 11.0):
				return spot
	return at


func _stand(who: StringName, at: Vector2) -> TdVerdict.Guest:
	var body := TdVerdict.Guest.new()
	body.radius = 8.0
	body.map = room.map
	room.world.add_child(body)
	var look := load("res://art/figures/%s.tres" % who) as FigureSheet
	body.dress(look, room.lights.figure_material(look, room.theme.atlas != null))
	body._sink = room.map.drop_at(at)
	body.place(at)
	body.aim = Vector2(0, 1)
	return body


func _pass_by(delta: float) -> void:
	_talk_left = maxf(_talk_left - delta, 0.0)
	for who: StringName in people:
		var body := people[who]
		var gap := room.player.ground - body.ground
		if gap.length() < HEAR * 1.6 and gap.length() > 1.0:
			body.aim = gap.normalized()
		if gap.length() < HEAR and who not in _met:
			_met.append(who)
			_talking = who
			_talk_left = LINE_TIME
			room.story.say(EndLines.WAITING[who], who)
		var is_talking := _talking == who and _talk_left > 0.0
		body.show_frame("talk" if is_talking else "idle", _clock * 0.5)


# --- 23:50 ----------------------------------------------------------------


## 屋裡的時間停住。這次按住的是哥哥。
func _stop_clock() -> void:
	stage = Stage.CLOCK
	_time = 0.0
	held = 0.0
	_has_begun = false
	_beat = -1
	coat = room.boss.data
	room.director = self
	room.world.process_mode = Node.PROCESS_MODE_DISABLED
	room.boss.visible = false
	room.player.visible = false
	room.exit_marker.visible = false
	_him = _stand(BROTHER, _free_spot(room.map.center + Vector2(26, 26)))
	_him.aim = Vector2(-1, -1).normalized()
	room._camera_at = camera_spot()


## 那天晚上電話響了多久。
func needed() -> float:
	return Story.held if Story.held > 0.0 else NEEDED


func _pose(otherwise: String) -> String:
	return "call" if _him.sheet.actions.has("call") else otherwise


func _hold(delta: float) -> void:
	_him.show_frame(_pose("idle"), _clock * 0.5)
	if _time < 1.6:
		return
	_has_begun = _has_begun or is_held
	if not is_held:
		return
	held = minf(held + delta, needed())
	var beat := int(held / needed() * RINGS)
	if beat != _beat and beat < RINGS:
		_beat = beat
		Sounds.play(&"ring")
	if held >= needed():
		# 手自己放開。他按掉了。
		Sounds.hush(&"ring")
		stage = Stage.HUNG_UP
		_time = 0.0


## 手機亮不亮，和開場口袋裡的閃法一樣。
func is_lit() -> bool:
	var beat := fmod(_clock, 1.6)
	return stage == Stage.CLOCK and (beat < 0.22 or absf(beat - 0.5) < 0.11)


func _begin_fight() -> void:
	stage = Stage.FIGHT
	room.job.is_home = true
	_time = 0.0
	_him.queue_free()
	room.director = null
	room.world.process_mode = Node.PROCESS_MODE_INHERIT
	room.boss.visible = true
	room.player.visible = true
	room.exit_marker.visible = true
	room._camera_at = room.player.position


func camera_spot() -> Vector2:
	return _him.position + Vector2(0, -26)


# --- 畫面 -----------------------------------------------------------------


func paint(on: Control) -> void:
	if stage == Stage.ROAD or stage == Stage.FIGHT and _time > 1.0:
		return
	if stage == Stage.FIGHT:
		on.draw_rect(Rect2(0, 0, 640, 360), Color(0.012, 0.01, 0.025, 1.0 - _time))
		return
	for top: float in [0.0, 334.0]:
		on.draw_rect(Rect2(0, top, 640, 26), Color(0.012, 0.01, 0.025))
	var tint := Color(TdVerdict.PHONE, 1.0 if is_lit() else 0.55)
	_draw_phone(on, tint)
	if stage == Stage.CLOCK:
		_draw_hold(on)
		return
	var shown := EndLines.HUNG_UP.left(floori((_time - 0.8) * 11.0)) if _time > 0.8 else ""
	var at := Vector2(320.0 - HudArt.width_of(EndLines.HUNG_UP, 16) * 0.5, 296)
	HudArt.say(on, at, shown, Color(1.0, 0.86, 0.72), 16)
	var dark := smoothstep(4.6, 5.5, _time)
	on.draw_rect(Rect2(0, 0, 640, 360), Color(0.012, 0.01, 0.025, dark))


## 桌上那支手機的畫面，時間停在 23:50。
func _draw_phone(on: Control, tint: Color) -> void:
	var box := Rect2(430, 58, 118, 116)
	on.draw_rect(box.grow(4.0), Color(0.04, 0.05, 0.08))
	var is_off := stage == Stage.HUNG_UP
	var face := Color(0.05, 0.08, 0.12) if is_off or not is_lit() else Color(0.16, 0.3, 0.42)
	on.draw_rect(box, face)
	on.draw_rect(box.grow(4.0), Color(0.3, 0.34, 0.44), false, 1.0)
	HudArt.say(on, box.position + Vector2(32, 34), "23:50", tint, 20)
	var words := "已拒接" if is_off else "來　電"
	var left := 59.0 - HudArt.width_of(words, 13) * 0.5
	HudArt.say(on, box.position + Vector2(left, 62), words, tint, 13)
	HudArt.say(on, box.position + Vector2(47, 94), "弟", tint, 22)


func _draw_hold(on: Control) -> void:
	if _time < 1.6:
		return
	var key := "X" if InputSetup.using_pad else "左鍵"
	var pulse := 0.72 + 0.28 * sin(_clock * 5.0)
	var box := Rect2(264, 284, 112, 28)
	on.draw_rect(box, Color(HudArt.INK, 0.88))
	on.draw_rect(box, Color(HudArt.BRASS, 1.0 if is_held else pulse), false, 1.0 + float(is_held))
	var words := "按住 %s" % key
	var at := Vector2(320.0 - HudArt.width_of(words, 15) * 0.5, 303)
	HudArt.say(on, at, words, Color(HudArt.GOLD, 1.0 if is_held else pulse), 15)
	if _has_begun:
		var spot := _him.position - room.camera.position + Vector2(320 + 26, 180 - 58)
		HudArt.say(on, spot.round(), "%.1f" % held, TdVerdict.PHONE, 20)
