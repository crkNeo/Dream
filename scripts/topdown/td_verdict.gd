class_name TdVerdict
extends Node
## 主線的王剩最後一點血停下來之後：客人說出真相，玩家按住一邊，決定打倒或放下燈。
## 兩邊都要按住，中途放開就恢復原狀；沒有時間限制。

enum Stage { STILL, TRUTH, CHOICE, WORD, DONE }
enum Side { STRIKE, SPARE }

## 按住多久才算。
const HOLD := 1.0
const STILL_TIME := 0.9
const LINE_TIME := 3.4
## 放開之後多快恢復。
const EASE := 3.0
const NEAR := 30.0
## 王和主角至少隔這麼開，才分得出誰是誰。
const ROOM := 48.0
## 忘記的那一刻，背對著他多久才轉回來。
const BLANK := 1.0
const WALK_LIMIT := 5.0
## 客人不站在門口，不然說完話就被門帶走，地上的東西來不及撿。
const DOOR_GAP := 64.0
## 畫面中央到選項上緣，留給腳的高度。
const FEET_ROOM := 82.0
const PHONE := Color(0.62, 0.86, 1.0)
## 說真相的時候，那一晚的樣子蓋滿畫面。最後一句才回到他面前。
const SHOTS: Dictionary[StringName, StringName] = {
	&"walt": &"bus", &"former": &"car", &"brother": &"phone",
}
const ACTIONS: Array[StringName] = [&"skill_1", &"interact"]

var stage := Stage.STILL
## 兩邊各按住了幾成。
var parts: Array[float] = [0.0, 0.0]
## 按著哪一邊。真人玩的時候每一格讀按鍵，檢查自己填。
var held: Array[bool] = [false, false]
var picked := -1
var guest: Guest
var shot: StoryShot

var _room: TdRoom
var _king: TdBoss
## 只有 Ines 的王口袋裡有手機，其他人是空的。
var _phone: Phone
var _time := 0.0
var _clock := 0.0
## 現在這句是誰說的。
var _speaker := &""
var _lines: Array[StoryLines.Line] = []
## 還差哪一邊沒放開過。說話時就按著的不算。
var _stale: Array[bool] = [true, true]
var _glow := 1.0
var _aside := Vector2.ZERO
var _was_scripted := false
## 走到客人面前了。
var _has_met := false
## 舉起燈之後，客人已經轉過頭去了。
var _has_turned := false
## 王停下來時站的地方。
var _stood := Vector2.ZERO


## 站在王後面的客人。
class Guest extends TdActor:
	func _draw() -> void:
		_draw_shadow()


## 大衣口袋裡的手機。一閃一閃，沒有人會解釋。
class Phone extends Node2D:
	var light := 0.0

	## 口袋在大衣右前方，背對鏡頭時看不到。
	func tuck_in(way: Vector2) -> void:
		var spot := way * 13.0 + way.orthogonal() * -8.0
		position = TdMap.to_screen(spot).round() + Vector2(0, -44)
		visible = TdMap.to_screen(way).y > -0.1

	func _draw() -> void:
		draw_rect(Rect2(-3, -4, 6, 9), Color(0.05, 0.05, 0.09))
		draw_rect(Rect2(-2, -3, 4, 6), PHONE * Color(1, 1, 1, light))
		draw_circle(Vector2.ZERO, 9.0, Color(PHONE, light * 0.22))


## 主線的王都會停下來，散客的照舊直接打倒。
static func is_for(job: Commission) -> bool:
	return job.is_main and Commission.MAINS.has(job.client_id)


## 稱呼客人用「她」還是「他」。
static func them(who: StringName) -> String:
	return "她" if who in StoryLines.WOMEN else "他"


static func create(host: TdRoom, king: TdBoss) -> TdVerdict:
	var verdict := TdVerdict.new()
	verdict._room = host
	verdict._king = king
	return verdict


func _ready() -> void:
	if _room.job.client_id == StoryLines.INES:
		_phone = Phone.new()
		_king.add_child(_phone)
	_stood = _king.ground
	_lines = StoryLines.truth(_room.job.client_id)


func _physics_process(delta: float) -> void:
	if not _room.player.scripted and stage != Stage.WORD:
		for side: int in ACTIONS.size():
			held[side] = Input.is_action_pressed(ACTIONS[side])
		if Input.is_action_just_pressed(&"interact"):
			skip()
	advance(delta)


## 已經看過的話，按一下就換下一句。
func skip() -> void:
	if stage == Stage.TRUTH and _time > 0.3:
		_time = LINE_TIME


## 事情還沒說完、還沒選完，門和夢的規則都先等著。
func is_busy() -> bool:
	return stage != Stage.DONE


func advance(delta: float) -> void:
	# 同歸於盡的話，先讓他醒，或用掉車票站起來。
	if not _room.player.is_alive():
		return
	_clock += delta
	_time += delta
	match stage:
		Stage.STILL:
			_room.player.is_hushed = true
			# 夢再暗，也要看得到他們說話；燈亮著，才看得出來有沒有放下。
			_room.player.glow = move_toward(_room.player.glow, 1.0, delta * 1.6)
			_step_back(delta)
			if _time >= STILL_TIME:
				_bring_guest()
				_next(Stage.TRUTH)
				if SHOTS.has(_room.job.client_id):
					shot = StoryShot.play(self, SHOTS[_room.job.client_id], 1)
				_speak()
		Stage.TRUTH:
			if _time >= LINE_TIME:
				_time = 0.0
				if _lines.is_empty():
					_room.story.subtitle_left = 0.0
					if is_instance_valid(shot):
						shot.leave()
					_glow = _room.player.glow
					_next(Stage.CHOICE)
				else:
					_speak()
		Stage.CHOICE:
			_choose(delta)
		Stage.WORD:
			_walk_over(delta)
	_show(delta)
	_pose()


func _next(to: Stage) -> void:
	stage = to
	_time = 0.0


func _speak() -> void:
	_speaker = _lines[0].who
	var line: StoryLines.Line = _lines.pop_front()
	_room.story.say(line.text, line.who)
	# 手機那張留到說完，要看到它響完七下、再也不亮。
	if _lines.is_empty() and is_instance_valid(shot) and shot.scene != &"phone":
		shot.leave()


## 從主角指向王。剛好疊在一起的話，就看王面對哪邊。
func _away() -> Vector2:
	var gap := _king.ground - _room.player.ground
	if gap.length() < 1.0:
		gap = -_king.aim if _king.aim != Vector2.ZERO else Vector2.RIGHT
	return gap.normalized()


## 貼在一起時退開。王後面是牆，就換主角退。
func _step_back(delta: float) -> void:
	var player := _room.player
	if _king.ground.distance_to(player.ground) >= ROOM:
		return
	var step := _away() * 70.0 * delta
	var before := _king.ground
	_king.shift(step)
	if _king.ground.distance_to(before) < step.length() * 0.5:
		player.shift(-step)
	_king.aim = -_away()
	_stood = _king.ground


## 客人站在王的後面，偏一邊，才不會被大衣整個擋住。
func _bring_guest() -> void:
	guest = Guest.new()
	guest.radius = 8.0
	guest.map = _room.map
	_room.world.add_child(guest)
	var look := load("res://art/figures/%s.tres" % _room.job.client_id) as FigureSheet
	guest.dress(look, _room.lights.figure_material(look, _room.theme.atlas != null))
	var away := _away()
	var best := _king.ground
	var widest := -9.0
	for turn: float in [0.8, -0.8, 1.2, -1.2, 1.6, -1.6, 2.2, -2.2]:
		var way := away.rotated(turn)
		var spot := _king.ground + way * 62.0
		var wide := absf(TdMap.to_screen(way).x) - absf(turn) * 0.2
		# 前面那格有東西的話，會被擋住看不到。
		var front := TdMap.cell_of(spot)
		for step: Vector2i in [Vector2i.ONE, Vector2i.RIGHT, Vector2i.DOWN]:
			if not _room.map.is_walkable(front + step):
				wide -= 0.6
		var is_free := _room.map.fits(spot, 9.0) and _room.map.has_sight(_king.ground, spot)
		is_free = is_free and spot.distance_to(_room.exit_marker.ground) > DOOR_GAP
		if is_free and wide > widest:
			widest = wide
			best = spot
	guest._sink = _room.map.drop_at(best)
	guest.place(best)
	guest.aim = -away
	guest.modulate.a = 0.0


func _choose(delta: float) -> void:
	var beside := (guest.ground - _king.ground).dot(_king.aim.orthogonal())
	_king.litter = -1.0 if beside > 0.0 else 1.0
	for side: int in parts.size():
		_stale[side] = _stale[side] and held[side]
	for side: int in parts.size():
		# 還沒放開過的那一鍵不算數，也不會擋住另一鍵。
		var is_split := held[1 - side] and not _stale[1 - side]
		var is_on := held[side] and not _stale[side] and not is_split
		var pace := 1.0 / HOLD if is_on else EASE
		parts[side] = move_toward(parts[side], 1.0 if is_on else 0.0, delta * pace)
	var player := _room.player
	var up := lerpf(_glow, 1.7, smoothstep(0.0, 1.0, parts[Side.STRIKE]))
	player.glow = lerpf(up, 0.05, smoothstep(0.0, 1.0, parts[Side.SPARE]))
	for side: int in parts.size():
		if parts[side] >= 1.0:
			_settle(side as Side)
			return


func _settle(side: Side) -> void:
	picked = side
	var player := _room.player
	_was_scripted = player.scripted
	player.scripted = true
	player.move_direction = Vector2.ZERO
	player.look = (guest.ground - player.ground).normalized()
	# 照地圖繞過去，中間隔著病床也走得到。
	_room.map.update_distance(guest.ground)
	var who := _room.job.client_id
	_lines = LateLines.farewell(who, side == Side.SPARE)
	if side == Side.STRIKE:
		_room.job.verdict = Commission.Verdict.STRUCK
		Sounds.play(&"king_down")
		_room.lights.flash(player.ground, Color(1.0, 0.82, 0.5), 320.0, 5.0, 0.7)
		Feel.shake(4.0)
		if _phone != null:
			_drop_phone()
		_king.fall()
	else:
		_room.job.verdict = Commission.Verdict.SPARED
		Sounds.play(&"lamp_down")
		var line := (guest.ground - player.ground).normalized().orthogonal()
		var side_of := signf((_king.ground - player.ground).dot(line))
		_aside = line * (side_of if side_of != 0.0 else 1.0)
	_next(Stage.WORD)


## 手機掉在牠站過的地方。亮著掉下來，然後才暗掉。
func _drop_phone() -> void:
	_phone.reparent(_room.world)
	var sink := _room.map.drop_at(_king.ground)
	_phone.position = TdMap.to_screen(_king.ground).round() + Vector2(0, 2 + sink)
	_phone.visible = true
	_phone.light = 1.0


## 走到客人面前，說一句自己也聽不到的話。
func _walk_over(delta: float) -> void:
	var player := _room.player
	if picked == Side.SPARE and _time < 1.0:
		_king.shift(_aside * 46.0 * delta)
	var wanted := 0.5 if picked == Side.SPARE else 1.0
	if _time > 0.8:
		player.glow = move_toward(player.glow, wanted, delta * 0.8)
	var offset := guest.ground - player.ground
	player.move_direction = Vector2.ZERO
	if _time < 1.2:
		return
	if not _has_met:
		if offset.length() > NEAR and _time < WALK_LIMIT:
			var is_close := offset.length() < TdMap.TILE * 1.4
			var way := offset if is_close else _room.map.path_direction(player.ground)
			player.move_direction = way.normalized()
			return
		_has_met = true
		_time = WALK_LIMIT
		player.aim = offset.normalized()
		guest.aim = -player.aim
		_speak()
	elif _time >= WALK_LIMIT + LINE_TIME:
		if _lines.is_empty():
			player.scripted = _was_scripted
			player.is_hushed = false
			_next(Stage.DONE)
			if _room.job.client_id == TdHome.BROTHER:
				EndingShow.begin(&"home" if picked == Side.SPARE else &"keeper")
			elif picked == Side.SPARE:
				_room.let_go(_stood)
		elif _lines.size() == 1 and picked == Side.STRIKE and not _has_turned:
			# 忘記了：先轉過頭去，再回頭，像第一次見到你。
			_has_turned = true
			guest.aim = guest.aim.rotated(PI * 0.75)
			_time -= BLANK
		else:
			_time = WALK_LIMIT
			guest.aim = -player.aim
			_speak()


## 鏡頭把王、客人和主角都放進選項上面那一塊。
func camera_spot() -> Vector2:
	var hero := _room.player.position
	var box := Rect2(hero, Vector2.ZERO).expand(hero - Vector2(0, 50))
	if is_instance_valid(_king) and _king.is_alive():
		box = box.expand(_king.position).expand(_king.position - Vector2(0, _king.tall))
	if guest != null:
		box = box.expand(guest.position)
	# 離太遠就以主角為主，不能把他推出畫面；最低的腳要在選項上面。
	var spot := hero + (box.get_center() - hero).limit_length(130.0)
	return Vector2(spot.x, maxf(spot.y + 32.0, box.end.y - FEET_ROOM))


## 王、口袋、客人和主角的樣子，都照現在的進度擺。
func _show(delta: float) -> void:
	if is_instance_valid(_king) and _king.has_stopped:
		_king.grip = parts[Side.SPARE]
		_king.cower = parts[Side.STRIKE]
		# 主角站在牠後面時，大衣要透得過去，才看得到他放下燈。
		var gap := _room.player.position - _king.position
		var is_covering := gap.y < 0.0 and gap.y > -_king.tall and absf(gap.x) < 44.0
		var clear := 0.55 if is_covering else 1.0
		_king.modulate.a = move_toward(_king.modulate.a, clear, delta * 2.0)
	if _phone != null:
		_blink(delta)
	if guest != null:
		guest.modulate.a = minf(guest.modulate.a + delta * 1.4, 1.0)
		var is_talking := _speaker == _room.job.client_id and _room.story.subtitle_left > 1.0
		var mood := "talk" if is_talking else "idle"
		if _is_moved():
			mood = "weep"
		guest.show_frame(mood if guest.sheet.actions.has(mood) else "idle", _clock * 0.5)


## 說到最後一句，和等你決定的時候，他忍著不哭。放下燈之後，最後那句也是。
func _is_moved() -> bool:
	match stage:
		Stage.TRUTH:
			return _lines.is_empty()
		Stage.CHOICE:
			return true
		Stage.WORD:
			return picked == Side.SPARE and (not _has_met or _lines.is_empty())
	return false


## 口袋裡的手機一閃一閃，掉到地上就慢慢暗掉。
func _blink(delta: float) -> void:
	_phone.queue_redraw()
	if not is_instance_valid(_king) or not _king.has_stopped:
		_phone.light = maxf(_phone.light - delta * 0.5, 0.0)
		return
	var beat := fmod(_clock, 1.6)
	var is_lit := beat < 0.22 or absf(beat - 0.5) < 0.11
	_king.pocket = (1.0 - parts[Side.SPARE] * 0.6) if is_lit else 0.0
	_phone.light = _king.pocket
	_phone.tuck_in(_king.aim)


## 舉燈借施法的前兩格；放燈是單膝跪下，把燈擱在地上，再慢慢站起來。
func _pose() -> void:
	var player := _room.player
	if player.sheet == null or player.move_direction != Vector2.ZERO:
		return
	var has_knee := player.sheet.actions.has("kneel")
	if stage == Stage.CHOICE or (stage == Stage.WORD and _time < 0.8):
		if parts[Side.STRIKE] > 0.05:
			player.show_frame("cast", parts[Side.STRIKE] * 0.3)
		elif parts[Side.SPARE] > 0.05 and has_knee:
			player.show_frame("kneel", parts[Side.SPARE] * 0.99)
		elif parts[Side.SPARE] > 0.05:
			player.show_frame("down", parts[Side.SPARE] * 0.5)
	elif stage == Stage.WORD and picked == Side.SPARE and _time < 1.2 and has_knee:
		player.show_frame("kneel", 0.99 * (1.0 - (_time - 0.8) / 0.4))
	elif stage == Stage.WORD and _has_met and _speaker != _room.job.client_id and has_knee:
		# 對 Ines 說的那一句是蹲下來說的；對其他人，是伸出手。
		var title := "kneel" if _room.job.client_id == StoryLines.INES else "give"
		player.show_frame(title, clampf((_time - WALK_LIMIT) / 0.8, 0.0, 0.99))
