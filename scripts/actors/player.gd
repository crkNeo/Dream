class_name Player
extends Actor
## 主角：移動、閃避、提燈揮打三段。
## 規則：出招不能取消，收招可以用閃避取消；提早按的鍵會記住一小段時間。

signal attack_started(step_index: int)
signal attack_landed(target: Actor, hit: HitInfo)
signal dodged_attack

enum State { FREE, ATTACK, DODGE, HURT, DOWN }

const COAT := Color(0.29, 0.32, 0.47)
const COAT_DARK := Color(0.19, 0.21, 0.33)
const SKIN := Color(0.89, 0.76, 0.66)
const HAIR := Color(0.17, 0.14, 0.2)
const LIGHT := Color(1.0, 0.82, 0.45)

@export var tuning: PlayerTuning

var state := State.FREE
var state_time := 0.0
var step_index := 0
var dodge_cooldown_left := 0.0
## 為真時不讀鍵盤，改由測試程式下指令。
var scripted := false
var move_axis := 0.0
var attack_held := false

var _velocity := 0.0
var _attack_buffer := 0.0
var _dodge_buffer := 0.0
var _combo_left := 0.0
var _next_step := 0
var _invulnerable_left := 0.0
var _already_hit: Array[Actor] = []
var _walk_phase := 0.0
var _clock := 0.0


func _ready() -> void:
	add_to_group("player")
	max_health = tuning.max_sleep
	health = max_health


func _unhandled_input(event: InputEvent) -> void:
	if scripted or event.is_echo():
		return
	if event.is_action_pressed("skill_1"):
		press_attack()
	elif event.is_action_pressed("dodge"):
		press_dodge()


func _physics_process(delta: float) -> void:
	if not scripted:
		move_axis = signf(Input.get_axis("move_left", "move_right"))
		attack_held = Input.is_action_pressed("skill_1")
	if not Feel.is_frozen():
		tick(delta)


func press_attack() -> void:
	_attack_buffer = tuning.input_buffer


func press_dodge() -> void:
	_dodge_buffer = tuning.input_buffer


func current_step() -> AttackStep:
	return tuning.combo[step_index]


func is_invulnerable() -> bool:
	return _invulnerable_left > 0.0


func tick(delta: float) -> void:
	_clock += delta
	state_time += delta
	dodge_cooldown_left = maxf(dodge_cooldown_left - delta, 0.0)
	_invulnerable_left = maxf(_invulnerable_left - delta, 0.0)
	_tick_body(delta)

	match state:
		State.FREE:
			_tick_free(delta)
		State.ATTACK:
			_tick_attack(delta)
		State.DODGE:
			_tick_dodge(delta)
		State.HURT:
			if state_time >= tuning.hurt_time:
				_enter(State.FREE)

	_attack_buffer = maxf(_attack_buffer - delta, 0.0)
	_dodge_buffer = maxf(_dodge_buffer - delta, 0.0)
	queue_redraw()


## 被敵人打到時呼叫。閃避的無敵時間內會回傳 false。
func take_hit(hit: HitInfo) -> bool:
	if state == State.DOWN:
		return false
	if is_invulnerable():
		if state == State.DODGE:
			dodged_attack.emit()
		return false
	var landed := super.take_hit(hit)
	if not landed:
		return false
	_velocity = 0.0
	_combo_left = 0.0
	_next_step = 0
	if is_alive():
		_invulnerable_left = tuning.hurt_invulnerable
		_enter(State.HURT)
	else:
		_enter(State.DOWN)
	return true


func revive_at(x: float) -> void:
	position.x = x
	health = max_health
	facing = 1.0
	dodge_cooldown_left = 0.0
	_velocity = 0.0
	_knockback = 0.0
	_flash_left = 0.0
	_attack_buffer = 0.0
	_dodge_buffer = 0.0
	_combo_left = 0.0
	_next_step = 0
	_invulnerable_left = 0.0
	_already_hit.clear()
	_enter(State.FREE)


func _enter(next: State) -> void:
	state = next
	state_time = 0.0


func _wants_attack() -> bool:
	return _attack_buffer > 0.0 or (tuning.hold_to_attack and attack_held)


func _tick_free(delta: float) -> void:
	_combo_left = maxf(_combo_left - delta, 0.0)
	if _combo_left <= 0.0:
		_next_step = 0
	if _try_dodge():
		return
	if _wants_attack():
		_start_attack(_next_step)
		return

	var target_speed := move_axis * tuning.speed_px()
	var ramp := tuning.accel_time if move_axis != 0.0 else tuning.stop_time
	if ramp <= 0.0:
		_velocity = target_speed
	else:
		_velocity = move_toward(_velocity, target_speed, tuning.speed_px() / ramp * delta)
	if move_axis != 0.0:
		facing = move_axis
	_walk_phase += absf(_velocity) * delta * 0.09
	_shift(_velocity * delta)


func _start_attack(index: int) -> void:
	if move_axis != 0.0:
		facing = move_axis
	step_index = index
	_attack_buffer = 0.0
	_velocity = 0.0
	_already_hit.clear()
	_enter(State.ATTACK)
	attack_started.emit(index)


func _tick_attack(delta: float) -> void:
	var step := current_step()
	if state_time < step.hit_end() and not _blocked_ahead():
		_shift(facing * step.lunge / step.hit_end() * delta)
	if state_time >= step.startup and state_time - delta < step.hit_end():
		_strike(step)
	if state_time < step.hit_end():
		return

	if _try_dodge():
		return
	var follow_up := (step_index + 1) % tuning.combo.size()
	if state_time >= step.chain_time():
		if _wants_attack():
			_start_attack(follow_up)
			return
		if move_axis != 0.0:
			_finish_attack(follow_up)
			return
	if state_time >= step.total_time():
		_finish_attack(follow_up)


func _finish_attack(follow_up: int) -> void:
	_next_step = follow_up
	_combo_left = tuning.combo_window
	_enter(State.FREE)


## 前面貼著敵人時不再往前踏，避免穿過去。
func _blocked_ahead() -> bool:
	var probe := front_box(body_size.x * 0.5 + 10.0, body_size.y)
	for enemy: Actor in _enemies():
		if probe.intersects(enemy.hurtbox()):
			return true
	return false


func _enemies() -> Array[Actor]:
	var found: Array[Actor] = []
	for node: Node in get_tree().get_nodes_in_group("enemies"):
		var enemy := node as Actor
		if enemy != null and enemy.is_alive():
			found.append(enemy)
	return found


func _strike(step: AttackStep) -> void:
	var area := front_box(step.reach, step.height)
	for enemy: Actor in _enemies():
		if enemy in _already_hit or not area.intersects(enemy.hurtbox()):
			continue
		_already_hit.append(enemy)
		var hit := HitInfo.new()
		hit.is_crit = randf() < Damage.crit_chance(tuning.crit_base)
		hit.amount = Damage.base_amount(tuning.weapon_damage, step.power)
		if hit.is_crit:
			hit.amount *= tuning.crit_damage
		hit.direction = facing
		hit.knockback = step.knockback
		hit.staggers = step.staggers
		if enemy.take_hit(hit):
			Feel.freeze(step.hitstop)
			Feel.shake(maxf(step.shake, 2.0 if hit.is_crit else 0.0))
			attack_landed.emit(enemy, hit)


func _try_dodge() -> bool:
	if _dodge_buffer <= 0.0 or dodge_cooldown_left > 0.0:
		return false
	if move_axis != 0.0:
		facing = move_axis
	_dodge_buffer = 0.0
	_attack_buffer = 0.0
	_velocity = 0.0
	_knockback = 0.0
	_combo_left = 0.0
	_next_step = 0
	dodge_cooldown_left = tuning.dodge_cooldown
	_invulnerable_left = maxf(_invulnerable_left, tuning.dodge_invulnerable)
	_enter(State.DODGE)
	return true


func _tick_dodge(delta: float) -> void:
	# 最後一格只走剩下的時間，讓總距離剛好等於設定值。
	var usable := minf(delta, tuning.dodge_time - (state_time - delta))
	_shift(facing * tuning.dodge_px() / tuning.dodge_time * maxf(usable, 0.0))
	if state_time >= tuning.dodge_time - 0.0001:
		_enter(State.FREE)


# --- 佔位圖 ---------------------------------------------------------------


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 1.0))
	draw_rect(Rect2(-14, -1, 28, 3), Color(0, 0, 0, 0.35))
	if state == State.DOWN:
		draw_rect(Rect2(-24, -12, 34, 11), _tint(COAT))
		draw_circle(Vector2(16, -7), 7.0, _tint(SKIN))
		return
	if state == State.DODGE:
		_draw_dodge()
		return
	if is_invulnerable() and fmod(_clock, 0.12) < 0.06:
		return

	draw_set_transform(Vector2.ZERO, 0.0, Vector2(facing, 1.0))
	var walking := state == State.FREE and absf(_velocity) > 1.0
	var swing := sin(_walk_phase) * 6.0 if walking else 0.0
	var bob := absf(sin(_walk_phase)) * 1.5 if walking else sin(_clock * 2.4) * 0.7
	var lean := 0.0
	if state == State.ATTACK:
		lean = 4.0
	elif state == State.HURT:
		lean = -5.0

	draw_line(Vector2(-3, -17), Vector2(-3 - swing, 0), _tint(COAT_DARK), 5.0)
	draw_line(Vector2(3, -17), Vector2(3 + swing, 0), _tint(COAT_DARK), 5.0)
	var top := -38.0 - bob
	draw_colored_polygon(
		PackedVector2Array(
			[
				Vector2(-7 + lean, top),
				Vector2(7 + lean, top),
				Vector2(10, -13),
				Vector2(-11, -13),
			]
		),
		_tint(COAT)
	)
	draw_circle(Vector2(lean + 1.0, top - 4.0), 7.0, _tint(SKIN))
	draw_rect(Rect2(lean - 7.0, top - 12.0, 13.0, 6.0), _tint(HAIR))
	draw_rect(Rect2(lean - 7.0, top - 8.0, 4.0, 8.0), _tint(HAIR))
	_draw_lantern(Vector2(lean + 3.0, top + 6.0))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_dodge() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(facing, 1.0))
	for ghost: int in 3:
		var alpha := 0.32 - 0.1 * ghost
		draw_rect(Rect2(-12.0 - 16.0 * (ghost + 1), -26, 26, 24), Color(COAT, alpha))
	draw_rect(Rect2(-13, -27, 28, 25), _tint(COAT))
	draw_circle(Vector2(12, -24), 7.0, _tint(SKIN))
	draw_circle(Vector2(-9, -10), 4.0, LIGHT)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_lantern(shoulder: Vector2) -> void:
	var angle := 0.9
	var arm := 17.0
	if state == State.ATTACK:
		var step := current_step()
		var from := -2.3
		var to := 0.8
		if step_index == 1:
			from = 1.1
			to = -1.5
		elif step_index == 2:
			from = -2.9
			to = 1.1
		arm = 22.0
		if state_time < step.startup:
			angle = from
		else:
			var progress := clampf((state_time - step.startup) / step.active, 0.0, 1.0)
			angle = lerpf(from, to, progress)
			var fade := 1.0 - clampf((state_time - step.hit_end()) / 0.12, 0.0, 1.0)
			if fade > 0.0:
				var width := 12.0 if step.staggers else 7.0
				draw_arc(
					shoulder,
					step.reach - 10.0,
					minf(from, angle),
					maxf(from, angle),
					20,
					Color(LIGHT, 0.75 * fade),
					width
				)
	var hand := shoulder + Vector2.from_angle(angle) * arm
	draw_line(shoulder, hand, _tint(COAT_DARK), 4.0)
	var lamp := hand + Vector2(1, 6)
	draw_circle(lamp, 13.0, Color(LIGHT, 0.16))
	draw_rect(Rect2(lamp - Vector2(4, 5), Vector2(8, 10)), _tint(LIGHT))
	draw_rect(Rect2(lamp - Vector2(5, 6), Vector2(10, 2)), _tint(COAT_DARK))
