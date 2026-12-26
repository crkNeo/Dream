class_name TdPlayer
extends TdActor
## 斜俯視主角。數值共用 data/player_tuning.tres，方便和橫向版比較。

signal attack_landed(target: TdActor, hit: HitInfo, push: Vector2)
signal swung(step_index: int)
signal dodged_attack
signal skill_used(skill: Skill)
signal skill_released(skill: Skill)
## 冷卻還沒好就按。
signal skill_denied(skill: Skill)
signal shadow_grabbed(enemy: TdEnemy)
signal chase_finished(spots: Array[Vector2])
## 悄悄話傳到下一個人。order 從 0 開始。
signal whisper_begun
signal whispered(from: Vector2, to: Vector2, order: int)
signal skill_refused(reason: String)
signal hopped(from: Vector2, to: Vector2, target: Vector2)
signal bulb_broke(at: Vector2, heading: Vector2)
signal ticket_stuck(at: Vector2)
signal ticket_lost(at: Vector2)
## 同一隻身上的當票一起引爆。
signal tickets_torn(at: Vector2, count: int)
signal bell_rung(at: Vector2, reach: float, is_echo: bool)
signal stamp_landed(at: Vector2, reach: float)
signal alarm_shook(at: Vector2, reach: float, beat: int)
## 倒戈的敵人替主角擋下一次。
signal covered(by: TdEnemy)
## 傘或大衣的影子擋下一次。
signal guarded(words: String)
signal blasted(at: Vector2, reach: float)
## 裝備「受傷時震開敵人」。
signal shocked(at: Vector2, reach: float)

enum State { FREE, ATTACK, DODGE, HURT, DOWN, CAST }

## 三段揮打的半角，單位是度。
const HALF_ANGLES: Array[float] = [55.0, 55.0, 80.0]
## 技能還沒放出來就被打斷，等這麼久就能再放。
const BROKEN_COOLDOWN := 0.5
## 收招後到下一招至少隔多久。
const AFTER_GAP := 0.15
const SWAP_SLOT := 1
## 手把自動瞄準的距離。
const PAD_REACH := 200.0
## 接了「連發重放」的揮打，隔多久補上第二道。
const ECHO_GAP := 0.1
## 不管多少東西一起拖，最多慢掉這麼多，才不會走不動。
const DRAG_MOST := 0.65

@export var tuning: PlayerTuning
## 右鍵、Q、E 依序放什麼。
@export var loadout: Array[SkillData] = []
## 和 Q 輪流換的技能。技能架做好之前先這樣試。
@export var bench: Array[SkillData] = []

var state := State.FREE
var state_time := 0.0
var step_index := 0
var dodge_cooldown_left := 0.0
var scripted := false
## 真人在操作時幫忙對準。檢查和錄影自己決定方向，不幫。
var has_aim_help := false
## 正推著右搖桿：完全照推的方向。
var is_stick_aiming := false
## 地面座標的移動方向，沒有移動時是零。
var move_direction := Vector2.ZERO
var look := Vector2(1, 0)
var attack_held := false
## 游標指著的地面位置，法術放在這裡。
var target_point := Vector2.ZERO
var skills: Array[Skill] = []
var spare: Array[Skill] = []
## 在改造台強化過的技能，倍率要乘多少。
var powers: Dictionary[StringName, float] = {}
## 敵人打人是平常的幾倍痛，跟著單子的階級走。
var harm := 1.0
var talents := Talents.new()
## 每一招接了哪些輔助。
var links: Dictionary[StringName, SupportSet] = {}
## 已經烙印、這趟用得到的招。
var branded: Array[StringName] = []
## 夢的規則「越來越暗」用的，1 是最亮。
var glow := 1.0
## 觸發輔助會自己放的招，不佔按鍵。
var triggers: Array[Trigger] = []
var casting: Skill
## 現在想不起來的那一招，放不出來。
var forgotten: Skill
## 夢的規則「頭上的燈」：站在光裡，不能放技能。
var is_lit := false
## 誰讓主角走得慢：x 是慢掉幾成，y 是還剩幾秒。0 號是夢的規則，其他是哪一隻怪。
var drags: Dictionary[int, Vector2] = {}
## 走路一共慢掉幾成，每個來源乘在一起。寫進來的算夢的規則那一份，不會蓋掉怪的。
var drag: float:
	get:
		var left := 1.0
		for part: Vector2 in drags.values():
			left *= 1.0 - part.x
		return minf(1.0 - left, DRAG_MOST)
	set(value):
		drags[0] = Vector2(value, INF)
## 王停下來了：不能揮打放招，也不會受傷。
var is_hushed := false:
	set(value):
		if value and not is_hushed:
			_stop_acting()
		is_hushed = value
## 剛剛做過什麼。
var tape := TdTape.new()
var keepsake := TdKeepsake.create(self)
## 還要多久才能放下一招。
var skill_gap_left := 0.0
## 夜班鞋：走路累積下一擊的力道。
var has_shoes := false
var stride := 0.0
## 正在用手把，畫面上的按鍵名稱要跟著換。
var using_pad := false

var _velocity := Vector2.ZERO
var _stride_used := 0.0
## 這一揮要多跨多遠，才打得到鎖定的敵人。
var _step_in := 0.0
var _attack_buffer := 0.0
var _dodge_buffer := 0.0
var _skill_buffer := 0.0
var _wanted_skill: Skill
var _combo_left := 0.0
var _next_step := 0
var _invulnerable_left := 0.0
var _already_hit: Array[TdActor] = []
## 這一揮已經讓手電筒亮過了。連發補的第二道不再算。
var _has_lit := false
## 第二道揮打：還有多久、第幾段、朝哪裡。
var _echo_left := 0.0
var _echo_index := 0
var _echo_aim := Vector2.RIGHT
var _echo_stride := 0.0
var _no_links := SupportSet.new()
## 每個敵人上次被打中的時間，天賦「越打越順」用。
var _last_hit: Dictionary[int, float] = {}
## 閃避反擊還剩多久。
var _riposte_left := 0.0
var _walk_phase := 0.0
var _clock := 0.0


func _ready() -> void:
	add_to_group("td_player")
	max_health = tuning.max_sleep + talents.sleep()
	health = max_health
	for data: SkillData in loadout:
		skills.append(Skill.create(data, self))
	for data: SkillData in bench:
		spare.append(Skill.create(data, self))
	Trigger.arm(self)
	add_child(keepsake)


func _unhandled_input(event: InputEvent) -> void:
	var stick := event as InputEventJoypadMotion
	var slide := event as InputEventMouseMotion
	if event is InputEventJoypadButton or (stick != null and absf(stick.axis_value) > 0.3):
		using_pad = true
	elif event is InputEventKey or event is InputEventMouseButton:
		using_pad = false
	elif slide != null and slide.relative.length() > 6.0:
		# 桌子震一下不算改用滑鼠。
		using_pad = false
	if scripted or event.is_echo():
		return
	if event.is_action_pressed("skill_1"):
		press_attack()
	elif event.is_action_pressed("dodge"):
		press_dodge()
	elif event.is_action_pressed("swap_skill"):
		swap_skill()


func _physics_process(delta: float) -> void:
	has_aim_help = not scripted
	if not scripted:
		var stick := Input.get_vector("move_left", "move_right", "move_up", "move_down")
		move_direction = TdMap.to_ground(stick).normalized()
		attack_held = Input.is_action_pressed("skill_1")
		# 扳機是類比訊號，用「剛按下」才不會一次按壓觸發好幾次。
		for index: int in skills.size():
			if Input.is_action_just_pressed("skill_%d" % (index + 2)):
				press_skill(index)
		if using_pad:
			var aiming := Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down")
			aim_with_pad(TdMap.to_ground(aiming).normalized())
		else:
			is_stick_aiming = false
			target_point = TdMap.to_ground(get_global_mouse_position())
			var mouse := target_point + Vector2(14, 14) - ground
			if mouse.length() > 4.0:
				look = mouse.normalized()
	if not Feel.is_frozen():
		tick(delta)


## 手把瞄準：右搖桿優先，沒推就瞄附近的敵人，這樣才能一邊後退一邊打。
func aim_with_pad(stick: Vector2) -> void:
	is_stick_aiming = stick != Vector2.ZERO
	if stick != Vector2.ZERO:
		look = stick
	elif move_direction != Vector2.ZERO:
		look = move_direction
	target_point = ground + look * TdMap.TILE * 2.5
	var best_rank := INF
	for enemy: TdActor in living_enemies():
		var offset := enemy.ground - ground
		if offset.length() > PAD_REACH or offset == Vector2.ZERO:
			continue
		# 躲在門裡的王看不見，不能因為瞄準就知道是哪一扇。
		if not enemy.visible:
			continue
		var facing := offset.normalized().dot(look)
		# 推了右搖桿就只瞄那個方向的敵人。
		if stick != Vector2.ZERO and facing < AimHelp.STICK_FACING:
			continue
		var rank := offset.length() * (1.3 - 0.3 * facing)
		# 正在幫忙的叛徒排最後。
		if (enemy as TdEnemy).is_in_love():
			rank += 1000.0
		if rank < best_rank and (map == null or map.has_sight(ground, enemy.ground)):
			best_rank = rank
			target_point = enemy.ground
	if best_rank < INF:
		look = (target_point - ground).normalized()


func press_attack() -> void:
	_attack_buffer = tuning.input_buffer


func press_dodge() -> void:
	_dodge_buffer = tuning.input_buffer


## 換掉 Q 的技能。冷卻跟著技能走，換來換去不會變快。
func swap_skill() -> void:
	if spare.is_empty() or casting == skills[SWAP_SLOT]:
		return
	if _wanted_skill == skills[SWAP_SLOT]:
		_skill_buffer = 0.0
	spare.append(skills[SWAP_SLOT])
	skills[SWAP_SLOT] = spare.pop_front()


## 放招途中或間隔中按的技能會記住，輪到就放。冷卻還很久的直接回報。
func press_skill(index: int) -> void:
	var skill := skills[index]
	if skill.cooldown_left > tuning.skill_buffer + skill_wait_left():
		skill_denied.emit(skill)
		return
	_wanted_skill = skill
	_skill_buffer = tuning.skill_buffer


## 還要等多久才輪得到下一招，包含這招剩下的動作。
func skill_wait_left() -> float:
	if casting == null:
		return skill_gap_left
	return maxf(skill_gap_left, casting.time_left() + AFTER_GAP)


func current_step() -> AttackStep:
	return tuning.combo[step_index]


## 第幾段揮打掃多寬。
func half_angle(index: int) -> float:
	return deg_to_rad(HALF_ANGLES[mini(index, HALF_ANGLES.size() - 1)])


func links_of(id: StringName) -> SupportSet:
	return links.get(id, _no_links)


## 技能進行中的短暫無敵。
func protect(seconds: float) -> void:
	_invulnerable_left = maxf(_invulnerable_left, seconds)


func is_invulnerable() -> bool:
	return _invulnerable_left > 0.0


func tick(delta: float) -> void:
	_clock += delta
	# 出手速度只影響揮打和放招的動作，不影響走路和閃避。
	var pace := delta * (talents.speed() if state in [State.ATTACK, State.CAST] else 1.0)
	state_time += pace
	dodge_cooldown_left = maxf(dodge_cooldown_left - delta, 0.0)
	_invulnerable_left = maxf(_invulnerable_left - delta, 0.0)
	for skill: Skill in skills + spare:
		skill.cooldown_left = maxf(skill.cooldown_left - delta, 0.0)
	skill_gap_left = maxf(skill_gap_left - delta, 0.0)
	_riposte_left = maxf(_riposte_left - delta, 0.0)
	talents.rush = talents.total(&"riposte") if _riposte_left > 0.0 else 0.0
	for who: int in drags.keys():
		drags[who] -= Vector2(0, delta)
		if drags[who].y <= 0.0:
			drags.erase(who)
	_tick_body(delta)
	_tick_echo(delta)
	_tick_keepsake(delta)
	if is_alive() and not is_hushed:
		for trigger: Trigger in triggers:
			trigger.tick(delta)
	match state:
		State.FREE:
			_tick_free(delta)
		State.ATTACK:
			_tick_attack(pace)
		State.DODGE:
			_tick_dodge(delta)
		State.CAST:
			_tick_cast(pace)
		State.HURT:
			if state_time >= tuning.hurt_time:
				_enter(State.FREE)
	_attack_buffer = maxf(_attack_buffer - delta, 0.0)
	_dodge_buffer = maxf(_dodge_buffer - delta, 0.0)
	if state != State.CAST and skill_gap_left <= 0.0:
		_skill_buffer = maxf(_skill_buffer - delta, 0.0)
	_animate()
	if is_alive():
		tape.record(self, delta)
	queue_redraw()


func receive(hit: HitInfo, direction: Vector2) -> bool:
	if state == State.DOWN or is_hushed:
		return false
	if is_invulnerable():
		if state == State.DODGE:
			dodged_attack.emit()
			for trigger: Trigger in triggers:
				if trigger.support.trigger == Trigger.DODGE:
					trigger.pull(ground)
		return false
	if hit.amount > 0.0 and _is_guarded(hit, direction):
		return false
	var full := hit.amount * talents.taken_damage() * harm
	hit.amount = keepsake.bear(full)
	if not super.receive(hit, direction):
		return false
	for trigger: Trigger in triggers:
		trigger.lose(full)
	_velocity = Vector2.ZERO
	_combo_left = 0.0
	_next_step = 0
	_skill_buffer = 0.0
	_echo_left = 0.0
	_drop_cast()
	if is_alive():
		_invulnerable_left = tuning.hurt_invulnerable
		_enter(State.HURT)
		if randf() < talents.total(&"shock"):
			_shock()
	else:
		_enter(State.DOWN)
	return true


## 傘、影子、倒戈的敵人，依序看有沒有人擋。
func _is_guarded(hit: HitInfo, way: Vector2) -> bool:
	var words := keepsake.block(hit, way)
	if words == "":
		return talents.total(&"stand_in") > 0.0 and _hide_behind()
	_invulnerable_left = tuning.hurt_invulnerable
	guarded.emit(words)
	return true


## 傳奇「別人的外套」：離最近的倒戈敵人替主角挨這一下，然後回神。
func _hide_behind() -> bool:
	var friend: TdEnemy = null
	for actor: TdActor in living_enemies():
		var enemy := actor as TdEnemy
		if enemy == null or not enemy.is_charmed():
			continue
		if friend == null or enemy.ground.distance_to(ground) < friend.ground.distance_to(ground):
			friend = enemy
	if friend == null:
		return false
	# 和受傷後一樣空一小段，同一招的好幾下才不會把倒戈的一次用完。
	_invulnerable_left = tuning.hurt_invulnerable
	covered.emit(friend)
	friend.is_spent = true
	return true


## 把身邊的敵人推開，不造成傷害。
func _shock() -> void:
	shocked.emit(ground, Damage.SHOCK_REACH)
	for enemy: TdActor in living_enemies():
		if enemy.ground.distance_to(ground) > Damage.SHOCK_REACH + enemy.radius * 0.5:
			continue
		if map == null or map.has_sight(ground, enemy.ground):
			var hit := HitInfo.new()
			hit.knockback = Damage.SHOCK_PUSH
			enemy.receive(hit, (enemy.ground - ground).normalized())


func heal(amount: float) -> void:
	var most := max_health * (Damage.LUCID_CAP if talents.total(&"lucid") > 0.0 else 1.0)
	health = maxf(health, minf(health + amount, most))


## 武器基礎傷害，加上天賦「清醒夢」。
func weapon() -> float:
	var lucid := talents.total(&"lucid") * (1.0 - health / max_health)
	return tuning.weapon_damage * (1.0 + lucid) * keepsake.strength()


func revive_at(at: Vector2) -> void:
	place(at)
	is_hushed = false
	health = max_health
	stride = 0.0
	drags.clear()
	_stride_used = 0.0
	dodge_cooldown_left = 0.0
	_velocity = Vector2.ZERO
	_knockback = Vector2.ZERO
	_flash_left = 0.0
	_attack_buffer = 0.0
	_dodge_buffer = 0.0
	_skill_buffer = 0.0
	_combo_left = 0.0
	_next_step = 0
	_invulnerable_left = 0.0
	# 換地圖時直接丟掉，不能觸發收刀特效。
	casting = null
	skill_gap_left = 0.0
	for skill: Skill in skills + spare:
		skill.cooldown_left = 0.0
	for trigger: Trigger in triggers:
		trigger.reset()
	_already_hit.clear()
	_echo_left = 0.0
	_last_hit.clear()
	_riposte_left = 0.0
	tape.clear()
	keepsake.reset()
	_enter(State.FREE)


func _enter(next: State) -> void:
	state = next
	state_time = 0.0


## 出手的那一刻把力道用掉，這一整下都吃得到。
func _spend_stride() -> void:
	_stride_used = stride
	stride = 0.0


func _wants_attack() -> bool:
	if is_hushed:
		return false
	return _attack_buffer > 0.0 or (tuning.hold_to_attack and attack_held)


func _tick_free(delta: float) -> void:
	_combo_left = maxf(_combo_left - delta, 0.0)
	if _combo_left <= 0.0:
		_next_step = 0
	if _try_dodge() or _try_skill():
		return
	if _wants_attack():
		_start_attack(_next_step)
		return
	var moving := move_direction != Vector2.ZERO
	var ramp := tuning.accel_time if moving else tuning.stop_time
	var speed := tuning.speed_px() * (1.0 + talents.total(&"move")) * (1.0 - drag)
	var target := move_direction * speed
	if ramp <= 0.0:
		_velocity = target
	else:
		_velocity = _velocity.move_toward(target, speed / ramp * delta)
	if moving:
		aim = move_direction
	_walk_phase += _velocity.length() * delta * 0.09
	var before := ground
	shift(_velocity * delta)
	if has_shoes:
		stride = Damage.add_stride(stride, ground.distance_to(before) / TdMap.TILE)


func _start_attack(index: int) -> void:
	aim = look
	step_index = index
	_step_in = 0.0
	var target := AimHelp.swing(self, current_step()) if has_aim_help else null
	if target != null:
		aim = (target.ground - ground).normalized()
		_step_in = AimHelp.step_in(self, target, current_step())
	_attack_buffer = 0.0
	_velocity = Vector2.ZERO
	_already_hit.clear()
	_has_lit = false
	_spend_stride()
	_enter(State.ATTACK)


func _tick_attack(delta: float) -> void:
	var step := current_step()
	if state_time < step.hit_end() and not _blocked_ahead():
		shift(aim * (step.lunge + _step_in) / step.hit_end() * delta)
	if state_time >= step.startup and state_time - delta < step.startup:
		swung.emit(step_index)
		tape.strike()
		keepsake.count_swing(step_index, _stride_used)
	if state_time >= step.startup and state_time - delta < step.hit_end():
		_strike(step_index, _already_hit)
	if state_time < step.hit_end():
		return
	if state_time - delta < step.hit_end() and links_of(Story.LANTERN).extra_casts() > 0:
		_echo_left = ECHO_GAP
		_echo_index = step_index
		_echo_aim = aim
		# 補刀之前可能已經接下一段，夜班鞋的加成要自己記著。
		_echo_stride = _stride_used
	if _try_dodge() or _try_skill():
		return
	var follow_up := (step_index + 1) % tuning.combo.size()
	if state_time >= step.chain_time():
		if _wants_attack():
			# 多出來的零頭帶到下一段，出手速度加一點點才有用。
			var spare_time := state_time - step.chain_time()
			_start_attack(follow_up)
			state_time = spare_time if spare_time < delta else 0.0
			return
		if move_direction != Vector2.ZERO:
			_finish_attack(follow_up)
			return
	if state_time >= step.total_time():
		_finish_attack(follow_up)


## 「連發重放」的第二道揮打：不佔動作，人已經在走也會補上。
func _tick_echo(delta: float) -> void:
	if _echo_left <= 0.0:
		return
	_echo_left -= delta
	if _echo_left > 0.0:
		return
	_strike_again(_echo_index, _echo_aim, _echo_stride, ground, 1.0)


## 傳奇「沒剪過的車票」撿到的那種：昨天的你在旁邊補一下。
func _tick_keepsake(delta: float) -> void:
	if not keepsake.tick(delta) or not is_alive() or is_hushed:
		return
	var power := talents.total(&"again")
	var it := keepsake
	_strike_again(it.ghost_index, it.ghost_aim, it.ghost_stride, it.ghost_at, power)


## 不佔動作的一下揮打：暫時站到那裡、朝那邊揮，揮完回到原本的樣子。
func _strike_again(index: int, facing: Vector2, used: float, at: Vector2, power: float) -> void:
	var before := [aim, _stride_used, _has_lit, ground]
	_has_lit = true
	aim = facing
	_stride_used = used
	place(at)
	swung.emit(index)
	place(before[3] as Vector2)
	_strike(index, [], power, at)
	aim = before[0]
	_stride_used = before[1]
	_has_lit = before[2]


func _finish_attack(follow_up: int) -> void:
	_next_step = follow_up
	_combo_left = tuning.combo_window
	_enter(State.FREE)


func _blocked_ahead() -> bool:
	for enemy: TdActor in living_enemies():
		if in_sector(enemy, radius + 10.0, 0.6):
			return true
	return false


## 放出來之後的收招可以閃避；沒有被打斷就一直做完。
func _tick_cast(delta: float) -> void:
	if casting == null:
		_enter(State.FREE)
		return
	var is_over := casting.tick(delta)
	if casting == null or state != State.CAST:
		return
	if casting.can_cancel() and _try_dodge():
		_drop_cast()
		return
	if is_over and casting.again():
		_enter(State.CAST)
		skill_used.emit(casting)
	elif is_over:
		_drop_cast()
		# 追擊本身就很長，收刀後也留一點空檔。
		skill_gap_left = maxf(skill_gap_left, AFTER_GAP)
		_enter(State.FREE)


func _try_skill() -> bool:
	if is_hushed or _skill_buffer <= 0.0 or _wanted_skill == null or skill_gap_left > 0.0:
		return false
	if _wanted_skill.cooldown_left > 0.0:
		return false
	_skill_buffer = 0.0
	var reason := Trigger.why_not(_wanted_skill)
	if reason != "":
		skill_refused.emit(reason)
		return false
	casting = _wanted_skill
	skill_gap_left = tuning.skill_gap
	_attack_buffer = 0.0
	_velocity = Vector2.ZERO
	_combo_left = 0.0
	_next_step = 0
	_spend_stride()
	casting.stride = _stride_used
	_enter(State.CAST)
	casting.start()
	skill_used.emit(casting)
	return true


## 手上的動作收掉，記住的按鍵也不算。
func _stop_acting() -> void:
	_attack_buffer = 0.0
	_skill_buffer = 0.0
	_echo_left = 0.0
	keepsake.calm()
	_velocity = Vector2.ZERO
	_drop_cast()
	if state != State.DODGE:
		_enter(State.FREE)


func _drop_cast() -> void:
	if casting == null:
		return
	if not casting.released:
		casting.cooldown_left = minf(casting.cooldown_left, BROKEN_COOLDOWN)
		skill_gap_left = 0.0
	casting.abort()
	casting = null


func living_enemies() -> Array[TdActor]:
	var found: Array[TdActor] = []
	for node: Node in get_tree().get_nodes_in_group("td_enemies"):
		var enemy := node as TdActor
		if enemy != null and enemy.is_alive() and not enemy.is_queued_for_deletion():
			found.append(enemy)
	return found


## at 是從哪裡揮，沒給就是主角站的地方。先看打得到誰再出傷，倒下的敵人看到的主角才在原位。
func _strike(index: int, struck: Array[TdActor], share := 1.0, at := Vector2.INF) -> void:
	var step := tuning.combo[index]
	var set_on := links_of(Story.LANTERN)
	var stood := ground
	var from := stood if at == Vector2.INF else at
	ground = from
	var found := living_enemies().filter(func(enemy: TdActor) -> bool:
		if enemy in struck or not in_sector(enemy, step.reach, half_angle(index)):
			return false
		return map == null or map.has_sight(from, enemy.ground))
	ground = stood
	for enemy: TdActor in found:
		struck.append(enemy)
		var hit := HitInfo.new()
		var strength: float = step.power * powers.get(Story.LANTERN, 1.0) * set_on.power() * share
		hit.increased = talents.increase(SkillData.Style.MELEE)
		hit.amount = Damage.base_amount(weapon(), strength, hit.increased, [_stride_used])
		talents.roll_crit(hit, tuning.crit_base, tuning.crit_damage)
		hit.knockback = step.knockback
		hit.staggers = step.staggers
		set_on.put_on(hit, tuning.weapon_damage)
		var push := (enemy.ground - from).normalized()
		var has_hit := deal(enemy, hit, push if push != Vector2.ZERO else aim, step.hitstop, step.shake)
		if has_hit and not _has_lit:
			_has_lit = true
			keepsake.ease()
			glow = minf(glow + Damage.GLOW_BACK, 1.0)


## 所有打到敵人的地方都走這裡，停頓、震動和數字才會一致。
func deal(enemy: TdActor, hit: HitInfo, push: Vector2, hitstop: float, shake: float) -> bool:
	bless(enemy, hit)
	var before := Trigger.ails_of(enemy)
	if not enemy.receive(hit, push):
		return false
	Trigger.notice(enemy, hit, before)
	Feel.freeze(hitstop)
	Feel.shake(maxf(shake, 2.0 if hit.is_crit else 0.0))
	attack_landed.emit(enemy, hit, push)
	return true


## 把「任何攻擊」都算的天賦加進這一下。
func bless(enemy: TdActor, hit: HitInfo, share: float = 1.0) -> void:
	var id := enemy.get_instance_id()
	var is_repeat: bool = _clock - _last_hit.get(id, -INF) <= Damage.REPEAT_TIME
	_last_hit[id] = _clock
	talents.add_to(hit, is_repeat, tuning.weapon_damage, share)
	keepsake.shine_on(enemy, hit)


func _try_dodge() -> bool:
	if _dodge_buffer <= 0.0 or dodge_cooldown_left > 0.0:
		return false
	if move_direction != Vector2.ZERO:
		aim = move_direction
	_dodge_buffer = 0.0
	_attack_buffer = 0.0
	# 閃避代表想離開，先前記住的技能不能再把人拉回去。
	_skill_buffer = 0.0
	_velocity = Vector2.ZERO
	_knockback = Vector2.ZERO
	_combo_left = 0.0
	_next_step = 0
	dodge_cooldown_left = tuning.dodge_cooldown * (1.0 - talents.total(&"dodge"))
	_invulnerable_left = maxf(_invulnerable_left, tuning.dodge_invulnerable)
	_riposte_left = tuning.dodge_time + Damage.RIPOSTE_TIME
	_enter(State.DODGE)
	keepsake.open()
	return true


func _tick_dodge(delta: float) -> void:
	var usable := minf(delta, tuning.dodge_time - (state_time - delta))
	shift(aim * tuning.dodge_px() / tuning.dodge_time * maxf(usable, 0.0))
	if state_time >= tuning.dodge_time - 0.0001:
		_enter(State.FREE)


# --- 畫面 -----------------------------------------------------------------


func _draw() -> void:
	_draw_shadow()


func _animate() -> void:
	if sheet == null:
		return
	match state:
		State.FREE:
			if _velocity.length() > 1.0:
				show_frame("walk", _walk_phase / TAU)
			else:
				show_frame("idle", _clock * 0.7)
		State.ATTACK:
			show_frame("attack_%d" % (step_index + 1), _swing_progress())
		State.DODGE:
			show_frame("dodge", state_time / tuning.dodge_time)
		State.CAST:
			if casting != null:
				show_frame(casting.pose(), casting.progress())
		State.HURT:
			show_frame("hurt", state_time / tuning.hurt_time)
		State.DOWN:
			show_frame("down", state_time / 0.55)
	set_effect(&"white", 0.8 if _flash_left > 0.0 else 0.0)
	# 受傷後的無敵時間，身影忽明忽暗。
	var blinks := is_invulnerable() and state == State.FREE and fmod(_clock, 0.12) < 0.05
	figure.self_modulate.a = 0.35 if blinks else 1.0


## 動作圖的前三成是出招，中間三成是命中，剩下是收招。
func _swing_progress() -> float:
	var step := current_step()
	if state_time < step.startup:
		return state_time / step.startup * 0.3
	if state_time < step.hit_end():
		# 從揮出去的那一格開始，命中停頓時才停在打中的姿勢。
		return 0.42 + (state_time - step.startup) / step.active * 0.2
	return 0.62 + (state_time - step.hit_end()) / step.recovery * 0.38


## 提燈照出來的光。燈跟著動作圖裡的提燈走。
func lantern_lamp() -> DreamLamp:
	var spot := Vector3(0, 0, 15)
	if sheet != null:
		spot = sheet.lamp_at(action, frame, FigureSheet.direction_of(aim))
	var power := 1.7
	if state == State.ATTACK or state == State.CAST:
		power = 2.5
	elif state == State.DOWN:
		power = 0.7
	power *= 1.0 + 0.04 * sin(_clock * 9.0) + 0.03 * sin(_clock * 23.0)
	var at := ground + Vector2(spot.x, spot.y)
	return DreamLamp.create(at, spot.z, 190.0, Color(1.0, 0.56, 0.22), power)
