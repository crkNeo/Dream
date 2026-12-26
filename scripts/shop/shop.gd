class_name Shop
extends Node2D
## 夢境鋪子。每晚從這裡開始，也在這裡結束。
## 格局：櫃台正對大門，門旁邊是委託牆，左邊隔出諮詢室。
## 流程都在這個檔案：開場 → 客人上門 → 櫃台簽當票 → 諮詢室睡著、開傳送門
## → 入夢 → 三選一 → 結算 → 下一晚。

const ART := "res://art/shop/"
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
## 燈還沒點的鋪子。
const UNLIT := Color(0.3, 0.32, 0.46)
const LAMP := Vector2(150, 156)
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
## 站在鋪子裡的客人是誰。
var guest_id := &""
var phone := ShopPhone.new()
var portal := ShopPortal.new()
var talk := TalkBox.new()
var ticket := TicketView.new()
var choice := ChoiceView.new()
var dawn := DawnView.new()
var start := StartView.new()
var upgrades := UpgradeView.new()
var ledger := TalentView.new()
var rack := LinkView.new()
var chest := GearView.new()
var pouch := ShardView.new()
## 第九晚自己那張當票，可以簽名。
var pen := SignView.new()
var volume := VolumeView.new()
## 越後面的畫在越上面，輸入也先給它。
var views: Array[ShopView] = [
	talk, ticket, choice, dawn, start, upgrades, ledger, rack, chest, pouch, pen, volume
]
## 過場或對話時主角不能走。
var is_busy := true
## 第一晚醒來，鋪子還是暗的，要自己把燈點亮。
var is_lit := true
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


func _ready() -> void:
	Story.set_crisp(true)
	RenderingServer.set_default_clear_color(Color(0.05, 0.035, 0.07))
	_build()
	_run.call_deferred()


func _build() -> void:
	_room.centered = false
	add_child(_room)
	add_child(ShopJars.new())
	var street := ShopWindow.new()
	street.shop = self
	add_child(street)
	_world.y_sort_enabled = true
	add_child(_world)
	for part: StringName in SOLID:
		_add_strips(part, SOLID[part])
	_add_strips(&"partition", PARTITION)
	portal.position = ShopActor.to_screen(PORTAL)
	_world.add_child(portal)
	_world.add_child(_chair_ticket)
	set_light("night")
	hero.setup(Gear.look(), BEHIND_COUNTER)
	hero.aim = TO_DOOR
	_world.add_child(hero)
	hero.walls.assign(SOLID.values())
	hero.walls.append_array(BLOCKS)
	phone.position = Vector2(0, _front_edge(SOLID[&"counter"], PHONE_AT.x) + 1.0)
	phone.offset = PHONE_AT - Vector2(24, 24) - phone.position
	_world.add_child(phone)
	var layer := CanvasLayer.new()
	add_child(layer)
	_overlay.shop = self
	layer.add_child(_overlay)
	_curtain.set_anchors_preset(Control.PRESET_FULL_RECT)
	_curtain.color = Color(0.02, 0.01, 0.03)
	_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_curtain)
	for view: ShopView in views:
		layer.add_child(view)
	talk.cue.connect(_on_cue)
	upgrades.upgraded.connect(Sounds.play.bind(&"ui_buy"))
	rack.linked.connect(Sounds.play.bind(&"ui_equip"))
	rack.returning.connect(_give_back)
	chest.changed.connect(Sounds.play.bind(&"ui_equip"))
	ticket.changed.connect(Sounds.play.bind(&"stamp"))
	Sounds.set_dreaming(false)
	Sounds.scene(&"air_shop", &"song_shop")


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
	if hero.sheet != Gear.look():
		hero.dress(Gear.look())
	hero.move = Vector2.ZERO
	if guest != null and talk.visible and guest.action in ["talk", "idle"]:
		# 輪到誰說話，誰才動。
		guest.action = "talk" if talk.current().who == guest_id else "idle"
	if is_busy or is_viewing():
		near = &""
		_quiet_left = QUIET_TIME
		return
	_quiet_left = maxf(_quiet_left - delta, 0.0)
	var stick := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	hero.move = TdMap.to_ground(stick).normalized()
	near = _find_near() if _quiet_left <= 0.0 else &""


func is_viewing() -> bool:
	return views.any(func(view: ShopView) -> bool: return view.visible)


func _unhandled_input(event: InputEvent) -> void:
	for index: int in range(views.size() - 1, -1, -1):
		if views[index].visible:
			var before := _state_of(views[index])
			var heard := Sounds.count
			if views[index].handle(event):
				if Sounds.count == heard:
					_tap(views[index], event, _state_of(views[index]) != before)
				get_viewport().set_input_as_handled()
			return
	if not is_busy and ShopView.is_cancel(event):
		volume.open()
		get_viewport().set_input_as_handled()
		return
	if is_busy or event is InputEventMouseButton or not ShopView.is_confirm(event):
		return
	if near != &"":
		get_viewport().set_input_as_handled()
		interact(near)


## 介面真的有反應才出聲：翻、選、退。買東西那些有自己的聲音，不會走到這裡。
func _tap(view: ShopView, event: InputEvent, has_changed: bool) -> void:
	var is_yes := ShopView.is_confirm(event)
	if view == talk:
		if is_yes:
			Sounds.play(&"ui_move")
	elif is_yes and (view.get(&"_refusal") or not has_changed):
		# 錢不夠、還沒選、放不下。滑鼠點到空的地方就不出聲。
		if has_changed or not event is InputEventMouseButton:
			Sounds.play(&"no")
	elif has_changed:
		Sounds.play(&"ui_back" if ShopView.is_cancel(event) else &"ui_ok" if is_yes else &"ui_move")


## 這個介面現在的樣子，用來比對一個輸入有沒有改到什麼。
func _state_of(view: ShopView) -> int:
	var parts: Array = [view.visible]
	for property: Dictionary in view.get_script().get_script_property_list():
		if property.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			var value: Variant = view.get(property.name as StringName)
			# 滑鼠在哪裡、物件裡面怎麼了不算。
			if value is bool or value is int or value is String or value is StringName:
				parts.append(value)
	return hash(parts)


## 碰得到的東西：名稱 → 站在哪裡碰。
func spots() -> Dictionary[StringName, Vector2]:
	if not is_lit:
		return {&"lamp": LAMP}
	var found: Dictionary[StringName, Vector2] = {
		&"board": Vector2(158, 14),
		&"phone": Vector2(237, 150),
		&"ledger": Vector2(172, 150),
		&"shelf": Vector2(28, 40),
		&"bench": Vector2(266, 156),
		&"chest": Vector2(34, 194),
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
		&"ledger": "帳本", &"chest": "木箱",
		&"dream": "走進夢裡",
		&"seat": "椅子",
		&"guest": "說話", &"lamp": "把燈點亮",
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
			# 隔著櫃台也能聊。還沒談過的優先；談過了還在等的，不能擋住旁邊的東西。
			var is_new := Story.offered == null and Story.phase != Story.Phase.SLEEPING
			is_new = is_new and gap < hero.ground.distance_to(all[&"board"])
			gap = INF if gap >= TALK_REACH else 0.0 if is_new else REACH - 0.1
		if gap < best_gap:
			best = spot
			best_gap = gap
	return best


func interact(spot: StringName) -> void:
	if is_busy:
		return
	is_busy = true
	match spot:
		&"lamp":
			await _light_up()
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
			if _is_jar_wanted():
				await _find_jar()
			elif Story.records.is_empty():
				await talk.say(StoryLines.empty(&"shelf"))
			else:
				await rack.ask()
				await _hear_from(rack.sent_back)
		&"bench":
			if Story.records.is_empty():
				await talk.say(StoryLines.bench())
			else:
				await upgrades.ask()
		&"chest":
			if Story.bag.is_empty() and Gear.is_bare():
				await talk.say(StoryLines.empty(&"chest"))
			else:
				await chest.ask()
		&"ledger":
			if Story.records.is_empty():
				await talk.say(StoryLines.ledger())
			else:
				await ledger.ask()
	is_busy = false


# ---- 流程 ----


func _run() -> void:
	if not Story.is_started:
		Story.is_started = true
		if Story.load_game() or Story.is_too_new:
			if await start.ask():
				SaveFile.shelve(Story.save_path)
				Story.reset()
			elif Story.is_too_new:
				get_tree().quit()
				return
	if Story.phase == Story.Phase.OPENING and Story.held <= 0.0 and not Story.is_testing:
		# 新的一輪先看那一晚，再當那隻王，出了標題才在鋪子醒來。
		Story.travel(Story.PROLOGUE)
		return
	match Story.phase:
		Story.Phase.OPENING:
			await _open_first_night()
		Story.Phase.WAITING, Story.Phase.OFFERED:
			if Story.night > 1:
				await _start_free_night()
			else:
				await _curtain_up()
				await _guest_arrives(&"ines")
		Story.Phase.SLEEPING:
			await _back_from_waking()
		Story.Phase.CHOOSING:
			await _decide()
		Story.Phase.FREE:
			await _start_free_night()
		Story.Phase.MEMORY:
			await _pick_up_shoes()
			return
		Story.Phase.SIGNING:
			await _read_my_ticket()
			return
	is_busy = false


func _open_first_night() -> void:
	is_lit = false
	modulate = UNLIT
	await _watch(&"wake", 4.6)
	await _curtain_up()
	await _pause(0.6)
	var said := StoryLines.opening()
	await talk.say(said[0])
	await ticket.show_mine()
	await talk.say(said[1])
	Story.phase = Story.Phase.WAITING
	Story.save()
	hint = "左搖桿　走動　　B　把燈點亮" if InputSetup.using_pad else "WASD　走動　　F　把燈點亮"
	is_busy = false
	if ShopView.is_instant:
		_light_up()
	while not is_lit:
		await get_tree().process_frame
	# 燈亮了，才有人看得到這間鋪子。
	is_busy = true
	hint = ""
	await _pause(1.4)
	await _guest_arrives(&"ines")


func _light_up() -> void:
	Sounds.play(&"lamp_on")
	if not ShopView.is_instant:
		await create_tween().tween_property(self, "modulate", Color.WHITE, 0.7).finished
	modulate = Color.WHITE
	is_lit = true


## 客人第一次來。一段說完，他會停一下；要押的東西放到櫃台上，才簽票。
func _hear_out(scenes: Array[Array]) -> void:
	for index: int in scenes.size():
		if index > 0:
			guest.action = "idle"
			await _pause(0.5)
		await talk.say(scenes[index])
	if guest_id not in Commission.NO_TICKET:
		await guest.perform("give")


## 客人推門進來，直直走到櫃台前。
func _guest_arrives(who: StringName) -> void:
	hint = ""
	Sounds.play(&"bell")
	_add_guest(who, STREET)
	await guest.walk(WAY_IN)
	guest.face(hero.ground)
	hint = "和客人說話"
	is_busy = false


func _add_guest(who: StringName, at: Vector2) -> void:
	guest_id = who
	guest = ShopActor.new()
	guest.setup(load("res://art/figures/%s.tres" % who) as FigureSheet, at)
	guest.glow = hero.glow
	_world.add_child(guest)


## 今晚有沒有熟客要來，還沒說到話。沒有就是空的。
## Ines 第二、三晚一定來，第四晚只有烙印了才來。第五晚起，前面的人一人回來一次。
func _visitor() -> StringName:
	if Story.visited_night == Story.night:
		return &""
	if Story.night == 4:
		return &"ines" if Shelf.is_branded(&"ines") else &""
	if Story.night in [2, 3]:
		return &"ines" if Story.fate_of(&"ines") >= 0 else &""
	var later: Dictionary[int, StringName] = {5: &"paul", 6: &"theo", 7: &"grace", 8: &"walt"}
	var who: StringName = later.get(Story.night, &"")
	return who if Story.fate_of(who) >= 0 else &""


## 換場景回來時，沒說到話的人還站在櫃台前等：熟客排前面，再來才是今晚的主線。
func _keep_guest() -> void:
	var due := Commission.due()
	var has_come := Story.offered != null or Story.phase != Story.Phase.FREE
	if guest != null or not has_come:
		return
	if _visitor() != &"":
		_add_guest(_visitor(), GUEST_SPOT)
	elif due != null:
		_add_guest(due.client_id, GUEST_SPOT)
	else:
		return
	guest.aim = Vector2(0, 1)


func _meet_guest() -> void:
	hint = ""
	guest.face(hero.ground)
	hero.face(guest.ground)
	guest.action = "talk"
	if Story.fate_of(guest_id) >= 0:
		# 主線做完了，熟客只是路過。
		await talk.say(_visit_lines())
		await _end_visit()
		return
	if Story.phase == Story.Phase.SLEEPING and Story.job.client_id == guest_id:
		# Mara 不睡，罐子打開之後一直站在櫃台前。
		await talk.say(StoryLines.waits(guest_id))
		guest.action = "idle"
		hint = "走進諮詢室的傳送門"
		return
	var is_new := Story.offered == null
	if is_new:
		await _hear_out(StoryLines.first(guest_id))
		Story.offer(Commission.due())
	if Story.phase == Story.Phase.SLEEPING:
		await talk.say(StoryLines.busy(guest_id))
		guest.action = "idle"
		hint = "走進諮詢室的傳送門"
		return
	if not is_new:
		await talk.say(StoryLines.waits(guest_id))
	guest.action = "idle"
	if _is_jar_wanted():
		hint = "罐子在架子最裡面"
	elif guest_id in Commission.NO_TICKET:
		Story.accept(Story.offered)
		await _lie_down()
	else:
		await _sign_ticket()


func _visit_lines() -> Array[StoryLines.Line]:
	var fate := Story.fate_of(guest_id) as DreamRecord.Fate
	if Story.night < 5:
		return StoryLines.visit(Story.night, fate)
	# 烙印之後才還的，他已經忘了。
	var is_late := Story.records.any(func(one: DreamRecord) -> bool:
		return one.client_id == guest_id and one.is_left)
	if is_late:
		fate = DreamRecord.Fate.KEPT
	return LateLines.visit(guest_id, fate, is_late or Shelf.is_branded(guest_id))


## 第六晚的客人不簽票：她要的罐子早就在架子上了。
func _is_jar_wanted() -> bool:
	return Story.offered != null and Story.offered.client_id == LateLines.MARA \
		and Story.phase != Story.Phase.SLEEPING


func _find_jar() -> void:
	Sounds.play(&"door")
	await talk.say(LateLines.jar())
	Story.accept(Story.offered)
	await _open_portal()


## 熟客說完話就走，今晚的主線才進來。
func _end_visit() -> void:
	guest.action = "idle"
	Story.visited_night = Story.night
	Story.save()
	await _guest_leaves()
	await _open_doors()


## 當面談的客人，直接在櫃台簽當票，不用去看牆。
func _sign_ticket() -> void:
	var picked := await ticket.sign(Story.offered)
	if picked < 0:
		hint = "想好了，再和 %s 說話" % Story.offered.client
		return
	Sounds.play(&"stamp")
	Story.accept(Story.offered)
	await _lie_down()


func _lie_down() -> void:
	hint = "客人進諮詢室了"
	await guest.walk(TO_ROOM)
	await guest.sit(SEAT, Vector2(1, 0))
	await _pause(0.9)
	await _open_portal()


## 客人睡著，身邊就撕開一道傳送門。
func _open_portal() -> void:
	Sounds.play(&"door")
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
	Sounds.play(&"bell")
	_world.remove_child(guest)
	guest.queue_free()
	guest = null
	guest_id = &""


## 牆上只有散客的單子。他們不想露面，把票釘著就走。
func _read_board() -> void:
	if Story.phase == Story.Phase.SLEEPING:
		if Story.job.is_main:
			await talk.say(StoryLines.taken())
		elif await ticket.hold(Story.job) >= 0:
			Sounds.play(&"stamp")
			Story.give_up()
			portal.shut()
			_chair_ticket.visible = false
			set_light("night")
			await _open_doors()
		return
	if Story.board.is_empty():
		await talk.say(StoryLines.old_tickets())
		return
	var picked := await ticket.pick(Story.board)
	if picked < 0:
		return
	Sounds.play(&"stamp")
	Story.accept(Story.board[picked])
	_chair_ticket.visible = true
	await _pause(0.4)
	await _open_portal()


## 架上散客的夢要歸還。
func _give_back(dream: DreamRecord) -> void:
	# 疊在上面的時候，底下的架子不能跟著搖桿動。
	rack.is_grid = false
	var kind := await pouch.ask(dream.worth)
	rack.is_grid = true
	if kind < 0:
		return
	Shelf.give_back(dream, Gear.SHARDS[kind])
	rack.settle_down()


## 從架上把主線的夢還回去，本人不會再來一趟，東西和話都留在門口。
func _hear_from(given: Array[DreamRecord]) -> void:
	for dream: DreamRecord in given:
		var is_here := guest != null and dream.client_id == guest_id
		await talk.say(StoryLines.sent_back(dream.client_id, dream.is_left, is_here))
		if is_here:
			await _end_visit()


func _enter_dream() -> void:
	hint = ""
	await hero.walk([BY_PORTAL, PORTAL + Vector2(6, 4)])
	await _fade(Color(0.75, 0.97, 0.94), 0.7)
	Story.enter_dream()


## 客人還在椅子上睡。Mara 沒有睡，站在櫃台前等。
func _seat_guest() -> void:
	if Story.job.client_id == LateLines.MARA:
		_add_guest(LateLines.MARA, GUEST_SPOT)
		guest.face(hero.ground)
		return
	_add_guest(Story.job.client_id, SEAT)
	guest.sit(SEAT, Vector2(1, 0), true)


## 睡意歸零被趕出來。客人還在睡，門還開著。
func _back_from_waking() -> void:
	set_light("open")
	portal.tear_open()
	_chair_ticket.visible = not Story.job.is_main
	hero.place(BACK_FROM_DREAM)
	hero.aim = Vector2(1, 0)
	if Story.job.is_main:
		_seat_guest()
	_keep_guest()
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
		_seat_guest()
	_keep_guest()
	if is_main and Story.job.verdict == Commission.Verdict.NONE:
		# 王沒有停下來過的，回來才說出真相，再決定去留。
		await talk.say(StoryLines.truth(guest_id))
	var kind := -1
	var fate := await _pick_fate()
	while fate == DreamRecord.Fate.RETURNED and not is_main:
		kind = await pouch.ask(Story.job.returned())
		if kind >= 0:
			break
		fate = await choice.ask(Story.job)
	if fate != DreamRecord.Fate.RETURNED or not is_main:
		Sounds.play(&"stamp")
	var record := Story.settle(fate, Gear.SHARDS[kind] if kind >= 0 else &"")
	await _curtain_up()
	if is_main:
		var who := guest_id
		await _see_off(fate)
		if who == LateLines.FORMER:
			# 天還沒亮。先看完那一晚，再決定要不要簽名。settle() 已經記成 MEMORY。
			await _pick_up_shoes()
			return
		var thinks := LateLines.alone(who)
		if not thinks.is_empty():
			await talk.say(thinks)
		await _dawn_breaks()
	if record.points > 0:
		Sounds.play(&"point")
	await dawn.show_result(record, hero.position)
	if is_main:
		await _to_next_night()
	else:
		await _open_doors()


## 放下燈就是歸還；不用選清除或收押的客人，打下去就是不還。
func _pick_fate() -> DreamRecord.Fate:
	var job := Story.job
	if job.verdict == Commission.Verdict.SPARED:
		return DreamRecord.Fate.RETURNED
	if job.client_id == LateLines.MARA:
		return DreamRecord.Fate.KEPT
	if job.client_id == LateLines.FORMER:
		return DreamRecord.Fate.CLEARED
	return await choice.ask(job)


## 客人醒來說話、離開。有人會在門口又回頭說一句。
func _see_off(fate: DreamRecord.Fate) -> void:
	await _pause(0.5)
	if guest.action == "sleep":
		await guest.stand(BY_SEAT)
	guest.face(hero.ground)
	hero.face(guest.ground)
	await _pause(0.4)
	guest.action = "talk"
	var said := StoryLines.wakes(guest_id, fate)
	var is_back := fate == DreamRecord.Fate.RETURNED
	# 最後一句是把東西交給你。只有放下燈的，會在這時候看著你。
	await talk.say(said, said.size() - 1 if is_back else -1)
	guest.action = "idle"
	if is_back and Commission.legend_of(guest_id) != &"":
		# 東西遞過來，你伸手接。
		hero.perform("give")
		await guest.perform("give")
	var last := StoryLines.wakes(guest_id, fate, true)
	if not last.is_empty():
		var way: Array[Vector2] = [Vector2(82, 92), DOORWAY, Vector2(150, 70), WAY_IN[0]]
		await guest.walk(way if guest.ground.x < DOORWAY.x else [WAY_IN[0]] as Array[Vector2])
		guest.face(hero.ground)
		await _pause(0.5)
		# Lena 走出門口就找不到這間店了，不再認得你。
		await talk.say(last, 0 if is_back and guest_id != LateLines.LENA else -1)
	await _guest_leaves()


func _dawn_breaks() -> void:
	await _fade(Color(0.95, 0.72, 0.56), 0.9)
	set_light("dawn")
	await _curtain_up()


func _to_next_night() -> void:
	await _fade(Color(0.02, 0.01, 0.03), 0.8)
	Story.next_night()
	set_light("night")
	hero.place(BEHIND_COUNTER)
	hero.aim = TO_DOOR
	await _start_free_night()


## 第九晚：拿起那雙紅鞋，接著從 Ines 的眼睛看那一晚。
func _pick_up_shoes() -> void:
	set_light("night")
	if _curtain.color.a > 0.0:
		hero.place(BACK_FROM_DREAM)
		await _curtain_up()
	await talk.say(EndLines.shoes())
	await _fade(Color(0.01, 0.01, 0.02), 1.2)
	Story.travel(Story.WARD)


## 看完那一晚：抽屜裡自己的那張當票，抵押品那一欄浮出字來。
func _read_my_ticket() -> void:
	set_light("night")
	hero.place(BEHIND_COUNTER)
	hero.aim = TO_DOOR
	await _curtain_up()
	await _pause(0.8)
	var is_signed := await pen.ask()
	await talk.say(EndLines.pen(is_signed))
	if is_signed:
		await _watch(&"sign", 5.4)
		await _fade(Color(0.01, 0.01, 0.02), 0.3)
		Story.ending = &"again"
		Story.travel(Story.OVERTURE)
		return
	await _dawn_breaks()
	if Story.last_record != null:
		await dawn.show_result(Story.last_record, hero.position)
	await _to_next_night()
	is_busy = false


## 第二晚起：熟客先來一趟，接著是今晚的主線。散客單隨時能接。
func _start_free_night() -> void:
	_keep_guest()
	await _curtain_up()
	if guest == null and _visitor() != &"":
		await _pause(1.0)
		await _guest_arrives(_visitor())
	else:
		await _open_doors()


## 補滿委託牆。今晚的主線還沒處理的話，客人會進來等，不催。
func _open_doors() -> void:
	Story.refill_board()
	var due := Commission.due()
	if guest == null and due != null:
		await _pause(1.0)
		if due.client_id == LateLines.BROTHER:
			# 七聲之後沒有停。這是第一次聽到。
			await talk.say(EndLines.eighth())
			await _pause(0.6)
		await _guest_arrives(due.client_id)
	hint = "櫃台前有客人。牆上的散客單也可以先接。"


# ---- 小工具 ----


func _on_cue(title: StringName) -> void:
	if title == &"ring":
		phone.ring_now()


func _pause(seconds: float) -> void:
	if not ShopView.is_instant:
		await get_tree().create_timer(seconds).timeout


## 看一張過場大圖。按一下就不看了。
func _watch(title: StringName, seconds: float) -> void:
	if ShopView.is_instant:
		return
	var shot := StoryShot.play(self, title, 20)
	while shot.age < seconds:
		await get_tree().process_frame
		var keys: Array[StringName] = [&"interact", &"dodge", &"skill_1"]
		if shot.age > StoryShot.FADE and keys.any(Input.is_action_just_pressed):
			break
	# 圖走了之後是黑的，不會閃一下鋪子。
	_curtain.color = Color(0.01, 0.01, 0.02)
	shot.leave()
	await _pause(StoryShot.FADE)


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
