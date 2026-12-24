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
signal tooth_broke(at: Vector2, heading: Vector2)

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
## 地面座標的移動方向，沒有移動時是零。
var move_direction := Vector2.ZERO
var look := Vector2(1, 0)
var attack_held := false
## 游標指著的地面位置，法術放在這裡。
var target_point := Vector2.ZERO
var skills: Array[Skill] = []
var spare: Array[Skill] = []
var casting: Skill
## 還要多久才能放下一招。
var skill_gap_left := 0.0
## 夜班鞋：走路累積下一擊的力道。
var has_shoes := false
var stride := 0.0
## 正在用手把，畫面上的按鍵名稱要跟著換。
var using_pad := false

var _velocity := Vector2.ZERO
var _stride_used := 0.0
var _attack_buffer := 0.0
var _dodge_buffer := 0.0
var _skill_buffer := 0.0
var _wanted_skill: Skill
var _combo_left := 0.0
var _next_step := 0
var _invulnerable_left := 0.0
var _already_hit: Array[TdActor] = []
var _walk_phase := 0.0
var _clock := 0.0


func _ready() -> void:
	add_to_group("td_player")
	max_health = tuning.max_sleep
	health = max_health
	for data: SkillData in loadout:
		skills.append(Skill.create(data, self))
	for data: SkillData in bench:
		spare.append(Skill.create(data, self))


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
			target_point = TdMap.to_ground(get_global_mouse_position())
			var mouse := target_point + Vector2(14, 14) - ground
			if mouse.length() > 4.0:
				look = mouse.normalized()
	if not Feel.is_frozen():
		tick(delta)


## 手把瞄準：右搖桿優先，沒推就瞄附近的敵人，這樣才能一邊後退一邊打。
func aim_with_pad(stick: Vector2) -> void:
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
		var facing := offset.normalized().dot(look)
		# 推了右搖桿就只瞄那個方向的敵人。
		if stick != Vector2.ZERO and facing < 0.8:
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


func half_angle() -> float:
	return deg_to_rad(HALF_ANGLES[mini(step_index, HALF_ANGLES.size() - 1)])


## 技能進行中的短暫無敵。
func protect(seconds: float) -> void:
	_invulnerable_left = maxf(_invulnerable_left, seconds)


func is_invulnerable() -> bool:
	return _invulnerable_left > 0.0


func tick(delta: float) -> void:
	_clock += delta
	state_time += delta
	dodge_cooldown_left = maxf(dodge_cooldown_left - delta, 0.0)
	_invulnerable_left = maxf(_invulnerable_left - delta, 0.0)
	for skill: Skill in skills + spare:
		skill.cooldown_left = maxf(skill.cooldown_left - delta, 0.0)
	skill_gap_left = maxf(skill_gap_left - delta, 0.0)
	_tick_body(delta)
	match state:
		State.FREE:
			_tick_free(delta)
		State.ATTACK:
			_tick_attack(delta)
		State.DODGE:
			_tick_dodge(delta)
		State.CAST:
			_tick_cast(delta)
		State.HURT:
			if state_time >= tuning.hurt_time:
				_enter(State.FREE)
	_attack_buffer = maxf(_attack_buffer - delta, 0.0)
	_dodge_buffer = maxf(_dodge_buffer - delta, 0.0)
	if state != State.CAST and skill_gap_left <= 0.0:
		_skill_buffer = maxf(_skill_buffer - delta, 0.0)
	_animate()
	queue_redraw()


func receive(hit: HitInfo, direction: Vector2) -> bool:
	if state == State.DOWN:
		return false
	if is_invulnerable():
		if state == State.DODGE:
			dodged_attack.emit()
		return false
	if not super.receive(hit, direction):
		return false
	_velocity = Vector2.ZERO
	_combo_left = 0.0
	_next_step = 0
	_skill_buffer = 0.0
	_drop_cast()
	if is_alive():
		_invulnerable_left = tuning.hurt_invulnerable
		_enter(State.HURT)
	else:
		_enter(State.DOWN)
	return true


func heal(amount: float) -> void:
	health = minf(health + amount, max_health)


func revive_at(at: Vector2) -> void:
	place(at)
	health = max_health
	stride = 0.0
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
	_already_hit.clear()
	_enter(State.FREE)


func _enter(next: State) -> void:
	state = next
	state_time = 0.0


## 出手的那一刻把力道用掉，這一整下都吃得到。
func _spend_stride() -> void:
	_stride_used = stride
	stride = 0.0


func _wants_attack() -> bool:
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
	var target := move_direction * tuning.speed_px()
	if ramp <= 0.0:
		_velocity = target
	else:
		_velocity = _velocity.move_toward(target, tuning.speed_px() / ramp * delta)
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
	_attack_buffer = 0.0
	_velocity = Vector2.ZERO
	_already_hit.clear()
	_spend_stride()
	_enter(State.ATTACK)


func _tick_attack(delta: float) -> void:
	var step := current_step()
	if state_time < step.hit_end() and not _blocked_ahead():
		shift(aim * step.lunge / step.hit_end() * delta)
	if state_time >= step.startup and state_time - delta < step.startup:
		swung.emit(step_index)
	if state_time >= step.startup and state_time - delta < step.hit_end():
		_strike(step)
	if state_time < step.hit_end():
		return
	if _try_dodge() or _try_skill():
		return
	var follow_up := (step_index + 1) % tuning.combo.size()
	if state_time >= step.chain_time():
		if _wants_attack():
			_start_attack(follow_up)
			return
		if move_direction != Vector2.ZERO:
			_finish_attack(follow_up)
			return
	if state_time >= step.total_time():
		_finish_attack(follow_up)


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
	if is_over:
		_drop_cast()
		# 追擊本身就很長，收刀後也留一點空檔。
		skill_gap_left = maxf(skill_gap_left, AFTER_GAP)
		_enter(State.FREE)


func _try_skill() -> bool:
	if _skill_buffer <= 0.0 or _wanted_skill == null or skill_gap_left > 0.0:
		return false
	if _wanted_skill.cooldown_left > 0.0:
		return false
	_skill_buffer = 0.0
	var reason := _wanted_skill.refusal()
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


func _strike(step: AttackStep) -> void:
	for enemy: TdActor in living_enemies():
		if enemy in _already_hit or not in_sector(enemy, step.reach, half_angle()):
			continue
		if map != null and not map.has_sight(ground, enemy.ground):
			continue
		_already_hit.append(enemy)
		var hit := HitInfo.new()
		hit.is_crit = randf() < Damage.crit_chance(tuning.crit_base)
		hit.amount = Damage.base_amount(tuning.weapon_damage, step.power, 0.0, [_stride_used])
		if hit.is_crit:
			hit.amount *= tuning.crit_damage
		hit.knockback = step.knockback
		hit.staggers = step.staggers
		var push := (enemy.ground - ground).normalized()
		deal(enemy, hit, push if push != Vector2.ZERO else aim, step.hitstop, step.shake)


## 所有打到敵人的地方都走這裡，停頓、震動和數字才會一致。
func deal(enemy: TdActor, hit: HitInfo, push: Vector2, hitstop: float, shake: float) -> bool:
	if not enemy.receive(hit, push):
		return false
	Feel.freeze(hitstop)
	Feel.shake(maxf(shake, 2.0 if hit.is_crit else 0.0))
	attack_landed.emit(enemy, hit, push)
	return true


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
	dodge_cooldown_left = tuning.dodge_cooldown
	_invulnerable_left = maxf(_invulnerable_left, tuning.dodge_invulnerable)
	_enter(State.DODGE)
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
