class_name Shop
extends Node2D
## 夢境鋪子。每晚從這裡開始，也在這裡結束。
## 格局：櫃台正對大門，門旁邊是委託牆，左邊隔出諮詢室。
## 流程都在這個檔案：開場 → 客人上門 → 櫃台簽當票 → 諮詢室睡著、開傳送門
## → 入夢 → 三選一 → 結算 → 下一晚。

const ART := "res://art/shop/"
const HERO := preload("res://art/figures/hero.tres")
const INES := preload("res://art/figures/ines.tres")
## 家具佔的地面，順序是 x、y、寬、深。底線前面是哪一張圖。
const SOLID := {
	&"counter": Rect2(138, 115, 120, 26),
	&"chair": Rect2(26, 113, 38, 36),
	&"table": Rect2(48, 166, 21, 21),
	&"bench": Rect2(274, 114, 28, 76),
	&"clutter_box": Rect2(6, 186, 20, 16),
	&"clutter_plant": Rect2(111, 179, 18, 17),
	&"clutter_stand": Rect2(282, 6, 16, 16),
}
## 隔間只用來排前後，中間的開口可以走。
const PARTITION := Rect2(101, 0, 6, 204)
const BLOCKS: Array[Rect2] = [
	Rect2(0, 8, 20, 100), Rect2(101, 0, 6, 60), Rect2(101, 106, 6, 98),
]
const DOORWAY := Vector2(104, 83)
const SEAT := Vector2(44, 131)
const BY_SEAT := Vector2(78, 126)
const PORTAL := Vector2(52, 78)
const BY_PORTAL := Vector2(78, 90)
## 從夢裡出來站的地方，不擋客人離開的路。
const BACK_FROM_DREAM := Vector2(42, 98)
const QUIET_TIME := 0.6
const STREET := Vector2(249, 8)
const GUEST_SPOT := Vector2(182, 94)
const BEHIND_COUNTER := Vector2(186, 160)
const PHONE_AT := Vector2(379, 250)
## 面向大門。
const TO_DOOR := Vector2(0, -1)
const TO_ROOM: Array[Vector2] = [Vector2(150, 88), DOORWAY, Vector2(82, 92), BY_SEAT]
const WAY_IN: Array[Vector2] = [Vector2(249, 40), GUEST_SPOT]
const REACH := 40.0
const TALK_REACH := 84.0

var hero := ShopActor.new()
var guest: ShopActor
var phone := ShopPhone.new()
var portal := ShopPortal.new()
var talk := TalkBox.new()
var ticket := TicketView.new()
var choice := ChoiceView.new()
var dawn := DawnView.new()
## 過場或對話時主角不能走。
var is_busy := true
var hint := ""
## 現在碰得到的東西，沒有就是空的。
var near := &""

var _room := Sprite2D.new()
var _world := Node2D.new()
var _strips: Array[Sprite2D] = []
var _chair_ticket := ShopChairTicket.new()
## 對話剛結束時先不收互動，才不會連按就做了下一件事。
var _quiet_left := 0.0
var _light := ""
var _curtain := ColorRect.new()
var _overlay := ShopOverlay.new()
var _phone_talks := 0
var _sounds: Dictionary[String, AudioStreamPlayer] = {}


func _ready() -> void:
	Story.set_crisp(true)
	RenderingServer.set_default_clear_color(Color(0.05, 0.035, 0.07))
	_build()
	_run.call_deferred()


func _build() -> void:
	_room.centered = false
	add_child(_room)
	add_child(ShopJars.new())
	_world.y_sort_enabled = true
	add_child(_world)
	for part: StringName in SOLID:
		_add_strips(part, SOLID[part])
	_add_strips(&"partition", PARTITION)
	portal.position = ShopActor.to_screen(PORTAL)
	_world.add_child(portal)
	_world.add_child(_chair_ticket)
	set_light("night")
	hero.setup(HERO, BEHIND_COUNTER)
	hero.aim = TO_DOOR
	_world.add_child(hero)
	hero.walls.assign(SOLID.values())
	hero.walls.append_array(BLOCKS)
	phone.position = Vector2(0, _front_edge(SOLID[&"counter"], PHONE_AT.x) + 1.0)
	phone.offset = PHONE_AT - Vector2(24, 24) - phone.position
	phone.rang.connect(func() -> void: Story.rings += 1)
	_world.add_child(phone)
	var layer := CanvasLayer.new()
	add_child(layer)
	_overlay.shop = self
	layer.add_child(_overlay)
	_curtain.set_anchors_preset(Control.PRESET_FULL_RECT)
	_curtain.color = Color(0.02, 0.01, 0.03)
	_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_curtain)
	for view: ShopView in [talk, ticket, choice, dawn]:
		layer.add_child(view)
	talk.cue.connect(_on_cue)
	for title: String in ["bell", "stamp", "door", "rain"]:
		var player := AudioStreamPlayer.new()
		player.stream = load("res://art/sound/%s.wav" % title) as AudioStream
		player.volume_db = -12.0
		add_child(player)
		_sounds[title] = player
	var rain := _sounds["rain"].stream as AudioStreamWAV
	if rain != null:
		rain.loop_mode = AudioStreamWAV.LOOP_FORWARD
		rain.loop_end = int(rain.get_length() * rain.mix_rate)
	_sounds["rain"].volume_db = -26.0
	_sounds["rain"].play()


## 家具切成直條，各自排前後，人才走得到後面。
func _add_strips(part: StringName, solid: Rect2) -> void:
	var middle := ShopActor.SCREEN.x
	var first := floori((middle + solid.position.x - solid.end.y - 12.0) / 8.0) * 8
	var last := ceili((middle + solid.end.x - solid.position.y + 12.0) / 8.0) * 8
	var column := first
	while column < last:
		var strip := Sprite2D.new()
		strip.centered = false
		strip.region_enabled = true
		strip.region_rect = Rect2(column, 0, 8, 360)
		strip.position = Vector2(column, _front_edge(solid, column + 4.0))
		strip.offset = Vector2(0, -strip.position.y)
		strip.set_meta(&"part", String(part).get_slice("_", 0))
		_world.add_child(strip)
		_strips.append(strip)
		column += 8


## 這一直條最靠近鏡頭的邊，在畫面上多高。
func _front_edge(solid: Rect2, column: float) -> float:
	var across := column - ShopActor.SCREEN.x
	var x := clampf(across + solid.end.y, solid.position.x, solid.end.x)
	var y := solid.end.y
	if across + solid.end.y > solid.end.x:
		y = clampf(solid.end.x - across, solid.position.y, solid.end.y)
	return ShopActor.SCREEN.y + (x + y) * 0.5


## 三種光：night 夜裡、open 傳送門打開、dawn 天亮。
func set_light(mode: String) -> void:
	if mode == _light:
		return
	_light = mode
	_room.texture = load(ART + "room_%s.png" % mode) as Texture2D
	for strip: Sprite2D in _strips:
		var part: String = strip.get_meta(&"part")
		strip.texture = load(ART + "%s_%s.png" % [part, mode]) as Texture2D
	phone.texture = load(ART + "phone_%s.png" % mode) as Texture2D
	hero.glow = (load(ART + "glow_%s.png" % mode) as Texture2D).get_image()
	if guest != null:
		guest.glow = hero.glow


func light() -> String:
	return _light


func _physics_process(delta: float) -> void:
	hero.move = Vector2.ZERO
	if is_busy or is_viewing():
		near = &""
		_quiet_left = QUIET_TIME
		return
	_quiet_left = maxf(_quiet_left - delta, 0.0)
	var stick := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	hero.move = TdMap.to_ground(stick).normalized()
	near = _find_near() if _quiet_left <= 0.0 else &""


func is_viewing() -> bool:
	return talk.visible or ticket.visible or choice.visible or dawn.visible


func _unhandled_input(event: InputEvent) -> void:
	for view: ShopView in [talk, ticket, choice, dawn]:
		if view.visible:
			if view.handle(event):
				get_viewport().set_input_as_handled()
			return
	if is_busy or event is InputEventMouseButton or not ShopView.is_confirm(event):
		return
	if near != &"":
		get_viewport().set_input_as_handled()
		interact(near)


## 碰得到的東西：名稱 → 站在哪裡碰。
func spots() -> Dictionary[StringName, Vector2]:
	var found: Dictionary[StringName, Vector2] = {
		&"board": Vector2(158, 14),
		&"phone": Vector2(237, 150),
		&"shelf": Vector2(28, 40),
		&"bench": Vector2(266, 156),
		&"seat": BY_SEAT,
	}
	if portal.is_open():
		found[&"dream"] = PORTAL
		found.erase(&"seat")
	if guest != null and guest.action != "sleep":
		found[&"guest"] = guest.ground
	return found


func label_of(spot: StringName) -> String:
	var names := {
		&"board": "看委託牆", &"phone": "電話", &"shelf": "架子", &"bench": "改造台",
		&"dream": "走進夢裡",
		&"seat": "椅子",
		&"guest": "說話",
	}
	return names[spot]


func _find_near() -> StringName:
	var best := &""
	var best_gap := REACH
	var all := spots()
	for spot: StringName in all:
		var gap := hero.ground.distance_to(all[spot])
		if spot == &"phone":
			# 電話在櫃台上，兩邊都碰得到。
			gap = minf(gap, hero.ground.distance_to(Vector2(237, 106)))
		elif spot == &"guest":
			# 隔著櫃台也能聊，而且比旁邊的東西優先。
			gap = 0.0 if gap < TALK_REACH else INF
		if gap < best_gap:
			best = spot
			best_gap = gap
	return best


func interact(spot: StringName) -> void:
	if is_busy:
		return
	is_busy = true
	match spot:
		&"guest":
			await _meet_guest()
		&"board":
			await _read_board()
		&"dream":
			await _enter_dream()
			return
		&"seat":
			await talk.say(StoryLines.seat())
		&"phone":
			await talk.say(StoryLines.phone(_phone_talks))
			_phone_talks += 1
		&"shelf":
			if Story.kept().is_empty():
				await talk.say(StoryLines.empty_shelf())
			else:
				await talk.say(_shelf_lines())
		&"bench":
			await talk.say(StoryLines.bench())
	is_busy = false


func _shelf_lines() -> Array[StoryLines.Line]:
	var lines: Array[StoryLines.Line] = []
	for record: DreamRecord in Story.kept():
		var held := record.nights_held(Story.night)
		var text := "%s的夢。押了 %d 晚。" % [record.client, held]
		if record.is_main:
			text += "再 %d 晚就烙印。" % maxi(3 - held, 0)
		lines.append(StoryLines.line(StoryLines.KEEPER, text))
	return lines.slice(0, 3)


# ---- 流程 ----


func _run() -> void:
	match Story.phase:
		Story.Phase.OPENING:
			await _open_first_night()
		Story.Phase.WAITING:
			await _curtain_up()
			await _guest_arrives()
		Story.Phase.OFFERED:
			await _curtain_up()
			await _guest_arrives()
		Story.Phase.SLEEPING:
			await _back_from_waking()
		Story.Phase.CHOOSING:
			await _decide()
		Story.Phase.FREE:
			await _start_free_night()
	is_busy = false


func _open_first_night() -> void:
	await _pause(0.8)
	await ticket.show_mine()
	await talk.say(StoryLines.opening())
	Story.phase = Story.Phase.WAITING
	await _curtain_up()
	is_busy = false
	hint = "左搖桿　走動　　B　查看" if InputSetup.using_pad else "WASD　走動　　F　查看"
	await _pause(3.0)
	while is_viewing():
		await get_tree().process_frame
	is_busy = true
	await _guest_arrives()


## Ines 推門進來，直直走到櫃台前。
func _guest_arrives() -> void:
	hint = ""
	_play("bell")
	_add_guest(STREET)
	await guest.walk(WAY_IN)
	guest.face(hero.ground)
	hint = "和客人說話"
	is_busy = false


func _add_guest(at: Vector2) -> void:
	guest = ShopActor.new()
	guest.setup(INES, at)
	guest.glow = hero.glow
	_world.add_child(guest)


func _meet_guest() -> void:
	hint = ""
	guest.face(hero.ground)
	hero.face(guest.ground)
	guest.action = "talk"
	if Story.night == 1:
		if Story.phase == Story.Phase.WAITING:
			await talk.say(StoryLines.ines_first())
			Story.offer(Commission.ines())
		else:
			await talk.say(StoryLines.ines_waits())
		guest.action = "idle"
		await _sign_ticket()
	else:
		await talk.say(StoryLines.ines_second(Story.fate_of(&"ines") as DreamRecord.Fate))
		guest.action = "idle"
		await _guest_leaves()
		_open_for_random()


## 當面談的客人，直接在櫃台簽當票，不用去看牆。
func _sign_ticket() -> void:
	var picked := await ticket.sign(Story.offered)
	if picked < 0:
		hint = "想好了，再和她說話"
		return
	_play("stamp")
	Story.accept(Story.offered)
	hint = "她進諮詢室了"
	await guest.walk(TO_ROOM)
	await guest.sit(SEAT, Vector2(1, 0))
	await _pause(0.9)
	await _open_portal()


## 客人睡著，身邊就撕開一道傳送門。
func _open_portal() -> void:
	_play("door")
	portal.tear_open()
	await _pause(0.35)
	set_light("open")
	hint = "走進諮詢室的傳送門"


func way_out(from: Vector2) -> Array[Vector2]:
	if from.x < DOORWAY.x:
		return [Vector2(82, 92), DOORWAY, Vector2(150, 70), Vector2(249, 40), STREET]
	return [Vector2(249, 40), STREET]


func _guest_leaves() -> void:
	await guest.walk(way_out(guest.ground))
	_play("bell")
	_world.remove_child(guest)
	guest.queue_free()
	guest = null


## 牆上只有散客的單子。他們不想露面，把票釘著就走。
func _read_board() -> void:
	if Story.phase == Story.Phase.SLEEPING:
		await talk.say(StoryLines.taken(Story.job.is_main))
		return
	if Story.board.is_empty():
		await talk.say(StoryLines.old_tickets())
		return
	var picked := await ticket.pick(Story.board)
	if picked < 0:
		return
	_play("stamp")
	Story.accept(Story.board[picked])
	_chair_ticket.visible = true
	await _pause(0.4)
	await _open_portal()


func _enter_dream() -> void:
	hint = ""
	await hero.walk([BY_PORTAL, PORTAL + Vector2(6, 4)])
	await _fade(Color(0.75, 0.97, 0.94), 0.7)
	Story.enter_dream()


## 睡意歸零被趕出來。客人還在睡，門還開著。
func _back_from_waking() -> void:
	set_light("open")
	portal.tear_open()
	_chair_ticket.visible = not Story.job.is_main
	hero.place(BACK_FROM_DREAM)
	hero.aim = Vector2(1, 0)
	if Story.job.is_main:
		_add_guest(SEAT)
		guest.sit(SEAT, Vector2(1, 0), true)
	await _curtain_up()
	if Story.just_woke:
		await talk.say(StoryLines.woke(Story.job.is_main))
	hint = "走進諮詢室的傳送門"


## 帶著夢回來：先決定去留，再回到鋪子。
func _decide() -> void:
	set_light("night")
	hero.place(BACK_FROM_DREAM)
	hero.aim = Vector2(1, 0)
	var is_main := Story.job.is_main
	if is_main:
		_add_guest(SEAT)
		guest.sit(SEAT, Vector2(1, 0), true)
	var fate := await choice.ask(Story.job)
	_play("stamp")
	var record := Story.settle(fate)
	await _curtain_up()
	if is_main:
		await _pause(0.5)
		await guest.stand(BY_SEAT)
		guest.face(hero.ground)
		hero.face(guest.ground)
		await _pause(0.4)
		guest.action = "talk"
		await talk.say(StoryLines.ines_wakes(fate))
		guest.action = "idle"
		await _guest_leaves()
		await _fade(Color(0.95, 0.72, 0.56), 0.9)
		set_light("dawn")
		await _curtain_up()
	await dawn.show_result(record)
	if is_main:
		await _fade(Color(0.02, 0.01, 0.03), 0.8)
		Story.next_night()
		set_light("night")
		hero.place(BEHIND_COUNTER)
		hero.aim = TO_DOOR
		await _start_free_night()
	else:
		_open_for_random()


## 第二晚起：熟客先來一趟，之後可以一直接隨機單。
func _start_free_night() -> void:
	await _curtain_up()
	var has_visited := false
	for record: DreamRecord in Story.records:
		has_visited = has_visited or record.night == Story.night
	if Story.fate_of(&"ines") >= 0 and not has_visited:
		await _pause(1.0)
		await _guest_arrives()
	else:
		_open_for_random()


func _open_for_random() -> void:
	Story.refill_board()
	hint = "第 %d 晚的主線還沒寫好。牆上的散客單可以一直接。" % Story.night


# ---- 小工具 ----


func _on_cue(title: StringName) -> void:
	if title == &"ring":
		phone.ring_now()


func _play(title: String) -> void:
	_sounds[title].play()


func _pause(seconds: float) -> void:
	if not ShopView.is_instant:
		await get_tree().create_timer(seconds).timeout


func _curtain_up() -> void:
	await _tween_curtain(0.0, 0.8)


func _fade(color: Color, seconds: float) -> void:
	_curtain.color = Color(color, _curtain.color.a)
	await _tween_curtain(1.0, seconds)


func _tween_curtain(alpha: float, seconds: float) -> void:
	if ShopView.is_instant:
		_curtain.color.a = alpha
		return
	var tween := create_tween()
	tween.tween_property(_curtain, "color:a", alpha, seconds)
	await tween.finished
