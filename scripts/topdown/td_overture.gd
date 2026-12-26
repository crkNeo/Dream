class_name TdOverture
extends TdDirector
## 開場：沒有標題也沒有選單，你就是第一晚那隻王，擋在 Ines 前面。
## 提燈的人倒了會再走回來，越來越會打。你一定會輸，最後只剩「按住：擋住他」。
## 秒數是玩家自己撐的，存進 Story.held，第一晚的鞋和第九晚都會用到。

enum Stage { DARK, FIGHT, FALL, HOLD, DROP, READ, WEAR, WALK, MOUTH, TITLE, DONE }

const COAT := preload("res://data/bosses/coat.tres")
const INES := preload("res://art/figures/ines.tres")
const SHOES := preload("res://art/figures/hero_night.tres")
## 偶數的場地會左右翻面，下面的格子就對不上了，一定要是奇數。第九晚也用這一張。
const SEED := 20270721
## 提燈的人從走廊哪一頭來，Ines 躲在哪一格。
const FAR := Vector2i(5, 12)
const STAND := Vector2i(18, 12)
const HIDE := Vector2i(20, 12)
## 最後擋著的時候面向哪邊：要面對鏡頭，才看得到口袋在閃。
const FRONT := Vector2(0, 1)
## 放開手多久才算放開，手滑一下不算。
const SLIP := 0.2
const LETTER := 26.0
## 「再當一次」的結局演多久。
const AGAIN_TIME := 20.0
const TITLE_TIME := 7.6
## 先把要做什麼讀完，提燈的人才走過來。
const READY := 4.0
const BLUR := Color(0.1, 0.07, 0.12)
const RIM := Vector3(1.0, 0.5, 0.16)

var room: TdRoom
var stage := Stage.DARK
## 檢查自己填。真人玩的時候每一格讀按鍵。
var is_held := false
var is_scripted := false
## 按住了幾秒。
var held := 0.0
## 他倒過幾次。
var falls := 0
var king: TdBossCoat
var ines := TdVerdict.Guest.new()

var _bot: TdBot
## 提燈的人繞過病床用的。
var _paths := AStarGrid2D.new()
var _time := 0.0
var _clock := 0.0
var _fought := 0.0
var _has_begun := false
var _released := 0.0
var _gone := 0.0
var _phone := TdVerdict.Phone.new()
var _glare := DreamGlow.new()
var _view := View.new()
var _loot: TdLoot
var _used: Dictionary[TdBoss.Move, bool] = {}
## 血條後面慢慢追上的那一段。
var _trail := 1.0


## 開場的字和黑幕。
class View extends Control:
	var show: TdOverture

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		show.paint(self)


func _init() -> void:
	# 等房間裡的人都動完，再擺姿勢。
	process_physics_priority = 10


func _ready() -> void:
	coat = COAT
	Story.set_crisp(false)
	room = (load(Story.DREAM) as PackedScene).instantiate() as TdRoom
	room.director = self
	room.places = [&"hospital"]
	add_child(room)
	room.build_arena(SEED)
	king = room.boss as TdBossCoat
	king._enter(TdEnemy.State.APPROACH)
	king.least_health = 1.0
	king.crushed.connect(_smash)
	king.acted.connect(func(act: TdBoss.Move) -> void: _used[act] = true)
	king.stopped.connect(_on_beaten)
	king.place(TdMap.cell_center(STAND))
	king.aim = Vector2.LEFT
	king.add_child(_phone)
	room.exit_marker.visible = false
	get_tree().call_group(TdChaser.GROUP, &"queue_free")
	ines.radius = 8.0
	ines.map = room.map
	room.world.add_child(ines)
	ines.dress(INES, room.lights.figure_material(INES, true))
	ines.place(TdMap.cell_center(HIDE))
	ines.aim = Vector2.LEFT
	_bot = TdBot.new(room)
	_paths.region = Rect2i(Vector2i.ZERO, room.map.size)
	_paths.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_paths.update()
	_read_floor()
	var him := room.player
	him.scripted = true
	him.tuning = him.tuning.duplicate() as PlayerTuning
	him.defeated.connect(_on_he_fell)
	_glare.material = DreamScenery.glow_material()
	_glare.z_index = 3
	room.world.add_child(_glare)
	_send_him(0)
	var layer := CanvasLayer.new()
	layer.layer = 3
	add_child(layer)
	_view.show = self
	_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_view)
	room._camera_at = camera_spot()


## 他從走廊那頭走過來。每倒一次就更會打。
func _send_him(times: int) -> void:
	var him := room.player
	var turn := mini(times, COAT.lives.size() - 1)
	him.max_health = COAT.lives[turn]
	him.tuning.weapon_damage = COAT.weapons[turn]
	him.revive_at(TdMap.cell_center(FAR))
	him.protect(0.6)
	_bot.delay = COAT.reactions[turn]


func _on_he_fell() -> void:
	if stage != Stage.FIGHT:
		return
	falls += 1
	_gone = 0.0


func _physics_process(delta: float) -> void:
	if not is_scripted:
		is_held = Input.is_action_pressed(&"skill_1") or Input.is_action_pressed(&"interact")
	if not Feel.is_frozen():
		advance(delta)


func _next(to: Stage) -> void:
	stage = to
	_time = 0.0


func advance(delta: float) -> void:
	_time += delta
	_clock += delta
	match stage:
		Stage.DARK:
			var ready := 1.6 if Story.ending == &"again" else READY
			if _time > ready - 0.5:
				_approach()
			# 從那件大衣的近景退開，接得上開頭動畫的最後一格。
			room.camera.zoom = Vector2.ONE * lerpf(2.4, 1.0, smoothstep(0.3, 1.6, _time))
			if _time >= ready:
				_next(Stage.FIGHT)
		Stage.FIGHT:
			_fight(delta)
		Stage.FALL:
			_fall()
		Stage.HOLD:
			_hold(delta)
		_:
			_play_out(delta)
	_hide_behind(delta)
	_shine(delta)


func _read_floor() -> void:
	for y: int in room.map.size.y:
		for x: int in room.map.size.x:
			var cell := Vector2i(x, y)
			_paths.set_point_solid(cell, not room.map.is_walkable(cell))


func _approach() -> void:
	var him := room.player
	var way := _paths.get_id_path(TdMap.cell_of(him.ground), TdMap.cell_of(king.ground), true)
	var to := king.ground if way.size() < 3 else TdMap.cell_center(way[1])
	him.move_direction = (to - him.ground).normalized()


func _fight(delta: float) -> void:
	_fought += delta
	if Story.ending == &"again" and _fought >= AGAIN_TIME:
		# 簽了名：你又站在這裡。演到這裡就夠了，玩家的紀錄不動。
		_next(Stage.TITLE)
		return
	var him := room.player
	if not him.is_alive():
		_gone += delta
		him.move_direction = Vector2.ZERO
		if _gone > 1.7:
			_send_him(falls)
		return
	if _fought > COAT.patience:
		him.tuning.weapon_damage += delta * 14.0
	# 他遠遠走過來時不跑，也不會隔著半條走廊丟東西。
	var is_far := him.ground.distance_to(king.ground) > 210.0
	if is_far or not room.map.has_line(him.ground, king.ground):
		him.attack_held = false
		_approach()
	else:
		_bot.think()


func _on_beaten() -> void:
	if stage != Stage.FIGHT or Story.ending == &"again":
		return
	room.quiet()
	room.player.is_hushed = true
	room.player.attack_held = false
	room.player.move_direction = Vector2.ZERO
	king.is_locked = true
	king.way = Vector2.ZERO
	king.pose = "trip"
	_next(Stage.FALL)


## 倒下去，眼前一黑，再睜眼時已經又擋在她前面。
func _fall() -> void:
	if _time < 0.6:
		king.pose_part = _time / 0.6
	elif _time < 1.9:
		king.pose = "down"
		king.pose_part = _time * 0.6
	elif _time < 2.1:
		_take_places()
	elif _time < 3.2:
		king.pose = "bar"
		king.pose_part = 1.0 - smoothstep(0.0, 1.0, (_time - 2.1) / 1.0)
	else:
		_next(Stage.HOLD)


func _take_places() -> void:
	king.place(TdMap.cell_center(STAND))
	king.aim = FRONT
	ines.place(king.ground - FRONT * 46.0 + Vector2(14, 0))
	ines.aim = FRONT
	king.modulate.a = 1.0
	room.player.place(king.ground + FRONT * 66.0)
	room.player.aim = -FRONT
	king.pose = "bar"
	king.pose_part = 1.0


## 擋住他。前幾秒放不開手，最多撐到像一通被按掉的電話那麼長。
func _hold(delta: float) -> void:
	if not _has_begun:
		_has_begun = is_held
		_time = 0.0
		king.pose_part = 0.0
		return
	held += delta
	_released = 0.0 if is_held else _released + delta
	var is_stuck := held < COAT.hold_least
	# 越久越撐不住，手慢慢往下掉。
	var tired := clampf(inverse_lerp(COAT.hold_least, COAT.hold_most, held), 0.0, 1.0)
	var slip := 0.35 if is_stuck and not is_held else 0.0
	king.pose_part = move_toward(king.pose_part, maxf(slip, tired * 0.5), delta * 1.2)
	king.figure.position.x = roundf(sin(_clock * 47.0) * (0.4 + tired * 1.6))
	var him := room.player
	him.show_frame("cast", 0.12 + 0.2 * smoothstep(0.0, 8.0, held))
	him.glow = 1.0 + 0.5 * smoothstep(0.0, COAT.hold_most, held)
	# 他一點一點往前頂。
	var close := lerpf(66.0, 47.0, clampf(held / COAT.hold_most, 0.0, 1.0))
	him.place(king.ground + FRONT * close)
	if not is_stuck and _released > SLIP or held >= COAT.hold_most:
		_let_go()


func _let_go() -> void:
	held = snappedf(clampf(held - _released, COAT.hold_least, COAT.hold_most), 0.1)
	Story.held = held
	king.figure.position.x = 0.0
	Feel.shake(6.0)
	room.lights.flash(king.ground, Color(1.0, 0.82, 0.5), 300.0, 3.4, 0.6)
	_next(Stage.DROP)


## 手放開之後，玩家只能看。
func _play_out(delta: float) -> void:
	var him := room.player
	match stage:
		Stage.DROP:
			_sink_down()
		Stage.READ:
			if him.ground.distance_to(_loot.ground) > 13.0 and _time < 2.0:
				him.move_direction = (_loot.ground - him.ground).normalized()
			else:
				him.move_direction = Vector2.ZERO
				him.show_frame("down", 0.5)
			if _time >= 6.4:
				_loot.queue_free()
				him.dress(SHOES, room.lights.figure_material(SHOES, true))
				him.has_shoes = true
				room.lights.flash(him.ground, Color(1.0, 0.42, 0.3), 90.0, 2.0, 0.5)
				_next(Stage.WEAR)
		Stage.WEAR:
			him.show_frame("down", 0.5 * (1.0 - smoothstep(0.2, 0.9, _time)))
			if _time >= 1.2:
				_next(Stage.WALK)
		Stage.WALK:
			var gap := ines.ground - him.ground
			him.move_direction = gap.normalized() * 0.42 if gap.length() > 27.0 else Vector2.ZERO
			if gap.length() < 95.0 and _time < 3.0:
				# 她往後退，退到沒有地方退。
				ines.shift(-FRONT * 17.0 * delta)
			if gap.length() <= 28.0 or _time > 7.0:
				him.aim = gap.normalized()
				_next(Stage.MOUTH)
		Stage.MOUTH:
			him.move_direction = Vector2.ZERO
			him.show_frame("whisper", minf(_time / 1.5, 1.0) * 0.5)
			if _time >= 1.5:
				_next(Stage.TITLE)
		Stage.TITLE:
			if _time >= TITLE_TIME and Story.ending == &"again":
				_next(Stage.DONE)
				EndingShow.finish(Story.Phase.SIGNING)
			elif _time >= TITLE_TIME:
				_next(Stage.DONE)
				Story.save()
				Story.travel(Story.SHOP)


## 大衣垮下來，掉出一雙紅鞋。口袋裡的光暗掉。
func _sink_down() -> void:
	if _time < 0.5:
		king.pose_part = lerpf(king.pose_part, 1.0, 0.2)
	elif _time < 1.1:
		king.pose = "trip"
		king.pose_part = (_time - 0.5) / 0.6
	else:
		king.pose = "down"
		king.pose_part = 0.0
	if _loot == null and _time >= 0.7:
		var item := GearItem.create(Gear.find_legend(&"night_shoes", false))
		_loot = TdLoot.create(item, "", king.ground + FRONT * 34.0 + Vector2(12, 0))
		_loot.position = TdMap.to_screen(_loot.ground).round()
		_loot.position.y += room.map.drop_at(_loot.ground)
		room.world.add_child(_loot)
	if _time >= 2.2:
		room.player.glow = 1.0
		_next(Stage.READ)


## 她一直躲在你背後：在你和提燈的人的連線上，你的另一邊。
func _hide_behind(delta: float) -> void:
	var is_walking := false
	if stage == Stage.FIGHT:
		var away := (king.ground - room.player.ground).normalized()
		var spot := king.ground + away * 58.0
		if not room.map.fits(spot, 9.0):
			spot = ines.ground
		var gap := spot - ines.ground
		if gap.length() > 16.0:
			var pace := minf(118.0 * delta, gap.length())
			ines.shift(gap.normalized() * pace)
			is_walking = true
		ines.aim = gap.normalized() if gap.length() > 40.0 else -away
	elif stage == Stage.WALK and _time < 3.0:
		is_walking = ines.ground.distance_to(room.player.ground) < 95.0
	ines.show_frame("walk" if is_walking else "idle", _clock * (1.6 if is_walking else 0.9))


## 燈太亮，看不到他的臉。口袋裡一閃一閃。
func _shine(delta: float) -> void:
	var him := room.player
	var is_near := stage >= Stage.READ
	him.figure.modulate = him.figure.modulate.lerp(Color.WHITE if is_near else BLUR, 0.08)
	him.set_effect_color(&"edge_light", RIM * (0.35 if is_near else 1.0))
	var lamp := him.lantern_lamp()
	_glare.position = TdMap.to_screen(lamp.ground)
	_glare.lift = 17.0
	var wide := 58.0 if stage < Stage.READ else 26.0
	_glare.reach = move_toward(_glare.reach, wide, delta * 40.0)
	var power := 0.95 if him.is_alive() else 0.0
	if stage == Stage.HOLD:
		_glare.reach = 58.0 + 26.0 * smoothstep(0.0, COAT.hold_most, held)
	_glare.color = Color(1.0, 0.78, 0.45) * power * (0.94 + 0.06 * sin(_clock * 11.0))
	_glare.queue_redraw()
	king.pocket = 0.0
	if stage in [Stage.FALL, Stage.HOLD, Stage.DROP]:
		var beat := fmod(_clock, 1.6)
		king.pocket = 1.0 if beat < 0.22 or absf(beat - 0.5) < 0.11 else 0.0
		if stage == Stage.DROP:
			king.pocket *= maxf(1.0 - _time, 0.0)
	_phone.light = king.pocket
	_phone.tuck_in(king.aim)
	_phone.visible = _phone.visible and king.pose in ["", "bar"]
	_phone.queue_redraw()


func camera_spot() -> Vector2:
	var him := room.player.position
	var it := king.position
	match stage:
		Stage.DARK, Stage.FIGHT:
			var lean := 0.38 if stage == Stage.FIGHT else 0.38 * smoothstep(0.7, 1.6, _time)
			return it + Vector2(0, -40) + (him - it).limit_length(260.0) * lean
		Stage.WALK, Stage.MOUTH, Stage.TITLE:
			return (him + ines.position) * 0.5 + Vector2(0, -24)
	return (him + it + ines.position) / 3.0 + Vector2(0, -34)


## 撞碎擋路的病床、推車和椅子，那一格就能走了。
func _smash(at: Vector2, reach: float) -> void:
	var is_any := false
	for child: Node in room.world.get_children():
		var thing := child as DreamSprite
		if thing == null or thing.spot == Vector2.INF or thing.is_queued_for_deletion():
			continue
		if thing.spot.distance_to(at) > reach + 22.0 or not _is_loose(thing):
			continue
		is_any = true
		thing.smash(at)
		var cell := TdMap.cell_of(thing.spot)
		for step: Vector2i in [Vector2i.ZERO, Vector2i.LEFT, Vector2i.UP, -Vector2i.ONE]:
			if room.map.type_at(cell + step) == DreamLayout.LOW:
				room.map.block(cell + step, false)
		room.effects.dust(thing.spot, 22)
		thing.spot = Vector2.INF
	if is_any:
		_read_floor()
		Feel.shake(6.0)
		Feel.freeze(0.03)


## 房子、樹和地面外的碎塊不會碎。
func _is_loose(thing: DreamSprite) -> bool:
	return room.map.type_at(TdMap.cell_of(thing.spot)) in [DreamLayout.LOW, DreamLayout.LAMP] \
		or thing.kind.begins_with("car")


# --- 畫面 -----------------------------------------------------------------


func paint(on: Control) -> void:
	var dark := 0.0
	match stage:
		Stage.DARK:
			dark = 1.0 - smoothstep(0.2, 1.5, _time)
		Stage.FALL:
			dark = smoothstep(0.9, 1.6, _time) * (1.0 - smoothstep(2.2, 2.9, _time))
		Stage.HOLD:
			dark = 0.0
		Stage.TITLE, Stage.DONE:
			dark = 1.0
	if stage >= Stage.FALL and stage < Stage.TITLE:
		_draw_letterbox(on)
	if stage == Stage.HOLD:
		_draw_edges(on, 0.35 + 0.5 * held / COAT.hold_most)
		_draw_hold(on)
	elif stage == Stage.READ:
		_draw_card(on)
	if stage in [Stage.DARK, Stage.FIGHT]:
		_draw_fight(on)
	if dark > 0.0:
		on.draw_rect(Rect2(0, 0, 640, 360), Color(0.015, 0.01, 0.025, dark))
	if stage >= Stage.TITLE:
		_draw_title(on)


func _wide(on: Control, y: float, text: String, tint: Color, font_size := 14) -> void:
	HudArt.say(on, Vector2(320.0 - HudArt.width_of(text, font_size) * 0.5, y), text, tint, font_size)


func _draw_letterbox(on: Control) -> void:
	for top: float in [0.0, 360.0 - LETTER]:
		on.draw_rect(Rect2(0, top, 640, LETTER), Color(0.015, 0.01, 0.025))


## 四邊往裡暗，越撐越窄。
func _draw_edges(on: Control, power: float) -> void:
	var edge := Color(0.02, 0.0, 0.03, power)
	var none := Color(edge, 0.0)
	var outer := [Vector2(0, 0), Vector2(640, 0), Vector2(640, 360), Vector2(0, 360)]
	var inner := [Vector2(190, 130), Vector2(450, 130), Vector2(450, 230), Vector2(190, 230)]
	for index: int in 4:
		var next := (index + 1) % 4
		on.draw_polygon(
			PackedVector2Array([outer[index], outer[next], inner[next], inner[index]]),
			PackedColorArray([edge, edge, none, none])
		)


func _draw_fight(on: Control) -> void:
	var clock := _clock
	var fade := clampf(clock - 1.4, 0.0, 1.0)
	if clock > 4.0 and clock < 7.4:
		var words := "不要讓他過來。".left(floori((clock - 4.0) * 9.0))
		_wide(on, 268.0, words, Color(1.0, 0.86, 0.72, clampf(7.4 - clock, 0.0, 1.0)), 16)
	if clock > 1.2 and clock < 10.0 and Story.ending != &"again":
		_draw_who(on, minf(clock - 1.2, 10.0 - clock))
	var health := king.health / king.max_health
	_trail = maxf(move_toward(_trail, health, get_physics_process_delta_time() * 0.25), health)
	var bar := Rect2(220, 340, 200, 5)
	on.draw_rect(bar.grow(2.0), Color(HudArt.INK, fade))
	on.draw_rect(Rect2(bar.position, Vector2(bar.size.x * _trail, 5)), Color(0.62, 0.52, 0.45, fade))
	on.draw_rect(Rect2(bar.position, Vector2(bar.size.x * health, 5)), Color(0.8, 0.17, 0.24, fade))
	var mine := "你的體力"
	HudArt.say(
		on, Vector2(212.0 - HudArt.width_of(mine, 11), 346), mine, Color(HudArt.TEXT, fade), 11
	)
	var pad := InputSetup.using_pad
	var rows: Array[Array] = [
		[TdBoss.Move.STALK, "左搖桿" if pad else "WASD", "走動"],
		[TdBoss.Move.SWEEP, "X" if pad else "左鍵", "揮開"],
		[TdBoss.Move.STOMP, "Y" if pad else "右鍵", "踩下去"],
		[TdBoss.Move.CHASE, "A" if pad else "空白鍵", "撞過去"],
	]
	if king.way != Vector2.ZERO:
		_used[TdBoss.Move.STALK] = true
	var at := Vector2(152, 326)
	for row: Array in rows:
		# 用過的就淡掉，沒用過的一直亮著。
		var light := fade * (0.4 if _used.has(row[0]) else 1.0)
		at.x += HudArt.say(on, at, row[1] as String, Color(HudArt.GOLD, light)) + 6.0
		at.x += HudArt.say(on, at, row[2] as String, Color(HudArt.TEXT, light)) + 22.0


## 剛接手時說清楚：哪個是你，後面是誰，要做什麼。
func _draw_who(on: Control, fade: float) -> void:
	var light := clampf(fade * 2.0, 0.0, 1.0)
	var middle := Vector2(320, 180) - room.camera.position
	for row: Array in [["你", king, 110.0, HudArt.GOLD], ["Ines", ines, 44.0, Color(1.0, 0.86, 0.72)]]:
		var at := (row[1] as Node2D).position + middle - Vector2(0, row[2] as float)
		at.x -= HudArt.width_of(row[0] as String, 14) * 0.5
		HudArt.say(on, at.round(), row[0] as String, Color(row[3] as Color, light), 14)
	_wide(on, 40.0, "你是那件大衣。別讓提燈的人走到她面前。", Color(HudArt.GOLD, light), 16)


func _draw_hold(on: Control) -> void:
	var key := "X" if InputSetup.using_pad else "左鍵"
	var pulse := 0.72 + 0.28 * sin(_clock * 5.0)
	var tint := Color(HudArt.GOLD, 1.0 if is_held else pulse)
	var box := Rect2(236, 284, 168, 28)
	on.draw_rect(box, Color(HudArt.INK, 0.88))
	on.draw_rect(box, Color(HudArt.BRASS, 1.0 if is_held else pulse), false, 1.0 + float(is_held))
	_wide(on, 303.0, "按住 %s　擋住他" % key, tint, 15)
	if not _has_begun:
		return
	var at := king.position - room.camera.position + Vector2(320 + 34, 180 - 66)
	HudArt.say(on, at.round(), "%.1f" % held, TdVerdict.PHONE, 20)
	if held < COAT.hold_least and not is_held:
		_wide(on, 276.0, "手放不開", HudArt.TEXT, 13)


## 那個人蹲下來比數值。最下面一條，是你剛剛撐的秒數。
func _draw_card(on: Control) -> void:
	if _time < 1.5:
		return
	var clock := _time - 1.5
	var fade := minf(clock * 3.0, 1.0)
	var base := _loot.item.base
	var box := Rect2(352, 70, 226, 116)
	on.draw_rect(box, Color(HudArt.INK, 0.94 * fade))
	if fade >= 1.0:
		HudArt.frame(on, box)
	var at := box.position + Vector2(12, 21)
	HudArt.say(on, at, "%s　傳奇" % base.title, Color(_loot.item.tint(), fade), 14)
	var lines := base.brief.split("\n")
	for index: int in lines.size():
		if clock > 0.4 + index * 0.35:
			HudArt.say(on, at + Vector2(0, 21 + index * 16), lines[index], HudArt.TEXT, 12)
	if clock > 1.9:
		var pop := clampf(1.0 - (clock - 1.9) * 2.0, 0.0, 1.0)
		on.draw_rect(Rect2(box.position + Vector2(10, 87), Vector2(206, 1)), HudArt.BRASS)
		var line := box.position + Vector2(12, 105)
		HudArt.say(on, line, "擋住他", HudArt.DIM, 13)
		var words := "%.1f 秒" % held
		line.x = box.end.x - 14.0 - HudArt.width_of(words, 15)
		HudArt.say(on, line, words, TdVerdict.PHONE.lerp(Color.WHITE, pop), 15)


func _draw_title(on: Control) -> void:
	# 畫面全黑了才換成清晰的解析度，看不到切換。
	if on.texture_filter != CanvasItem.TEXTURE_FILTER_LINEAR:
		on.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		if not Story.is_testing:
			Story.set_crisp(true)
	var out := 1.0 - smoothstep(TITLE_TIME - 1.0, TITLE_TIME - 0.2, _time)
	StartView.draw_corridor(on, smoothstep(0.7, 2.6, _time) * out, _time / TITLE_TIME, _time)
	var fade := smoothstep(2.4, 3.8, _time) * out
	if fade <= 0.0:
		return
	var font := ShopView.serif()
	on.draw_string(
		font, StartView.TITLE_AT, "夢境鋪子", HORIZONTAL_ALIGNMENT_LEFT, -1, 40,
		Color(HudArt.GOLD, fade)
	)
