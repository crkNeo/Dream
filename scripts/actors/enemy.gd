class_name Enemy
extends Actor
## 測試用敵人。can_attack 關閉就是不會動的沙包。

signal strike_started

enum State { APPROACH, WINDUP, STRIKE, RECOVER, STAGGER, DEAD }

@export var can_attack := true
@export var move_speed := 70.0
@export var damage := 12.0
@export var attack_range := 46.0
@export var strike_reach := 64.0
## 攻擊前的預告。GDD 規定至少 0.4 秒。
@export_range(0.4, 2.0, 0.05) var windup_time := 0.55
@export var strike_time := 0.12
@export var recover_time := 0.8
@export var stagger_time := 0.45
@export var color := Color(0.5, 0.27, 0.42)

var state := State.APPROACH
var state_time := 0.0
var home_x := 0.0

var _strike_resolved := false
var _clock := 0.0


func _ready() -> void:
	add_to_group("enemies")
	health = max_health
	home_x = position.x
	facing = -1.0


func _physics_process(delta: float) -> void:
	if not Feel.is_frozen():
		tick(delta)


func tick(delta: float) -> void:
	_clock += delta
	state_time += delta
	_tick_body(delta)
	var player := _find_player()
	if can_attack and player != null:
		_think(delta, player)
	elif state == State.STAGGER and state_time >= stagger_time:
		_enter(State.APPROACH)
	queue_redraw()


func take_hit(hit: HitInfo) -> bool:
	if not super.take_hit(hit):
		return false
	if not is_alive():
		_enter(State.DEAD)
	elif hit.staggers:
		_enter(State.STAGGER)
	return true


func respawn() -> void:
	position.x = home_x
	health = max_health
	_knockback = 0.0
	_flash_left = 0.0
	_strike_resolved = false
	facing = -1.0
	_enter(State.APPROACH)


func _find_player() -> Player:
	return get_tree().get_first_node_in_group("player") as Player


func _enter(next: State) -> void:
	state = next
	state_time = 0.0


func _think(delta: float, player: Player) -> void:
	match state:
		State.APPROACH:
			if not player.is_alive():
				return
			var gap := player.position.x - position.x
			if gap != 0.0:
				facing = signf(gap)
			if absf(gap) > attack_range:
				_shift(facing * move_speed * delta)
			else:
				_strike_resolved = false
				_enter(State.WINDUP)
		State.WINDUP:
			if state_time >= windup_time:
				_enter(State.STRIKE)
				strike_started.emit()
				_try_strike(player)
		State.STRIKE:
			_try_strike(player)
			if state_time >= strike_time:
				_enter(State.RECOVER)
		State.RECOVER:
			if state_time >= recover_time:
				_enter(State.APPROACH)
		State.STAGGER:
			if state_time >= stagger_time:
				_enter(State.APPROACH)


## 一次攻擊只判定一次：打中或被閃過都算結束。
func _try_strike(player: Player) -> void:
	if _strike_resolved or not player.is_alive():
		return
	if not front_box(strike_reach, body_size.y).intersects(player.hurtbox()):
		return
	_strike_resolved = true
	var hit := HitInfo.new()
	hit.amount = damage
	hit.direction = facing
	hit.knockback = 140.0
	if player.take_hit(hit):
		Feel.freeze(0.05)
		Feel.shake(3.0)


# --- 佔位圖 ---------------------------------------------------------------


func _draw() -> void:
	if state == State.DEAD:
		var fade := 1.0 - clampf(state_time / 0.35, 0.0, 1.0)
		if fade > 0.0:
			var spread := body_size.x * (1.0 + state_time * 3.0)
			draw_rect(
				Rect2(-spread * 0.5, -body_size.y * fade, spread, body_size.y * fade),
				Color(color, fade)
			)
		return

	draw_rect(Rect2(-body_size.x * 0.6, -1, body_size.x * 1.2, 3), Color(0, 0, 0, 0.35))
	if state == State.WINDUP:
		_draw_warning(clampf(state_time / windup_time, 0.0, 1.0))
	elif state == State.STRIKE:
		_draw_warning(1.0)

	var tilt := 0.0
	if state == State.STAGGER:
		tilt = -facing * 6.0
	elif state == State.WINDUP:
		tilt = -facing * 4.0
	elif state == State.STRIKE:
		tilt = facing * 9.0
	var half := body_size.x * 0.5
	var top := -body_size.y + sin(_clock * 3.0) * 1.0
	draw_colored_polygon(
		PackedVector2Array(
			[
				Vector2(-half * 0.7 + tilt, top),
				Vector2(half * 0.7 + tilt, top),
				Vector2(half, 0),
				Vector2(-half, 0),
			]
		),
		_tint(color)
	)
	if can_attack:
		var eye := Color(1.0, 0.45, 0.4) if state == State.WINDUP else Color(0.95, 0.9, 0.8)
		draw_rect(Rect2(tilt + facing * 4.0 - 4.0, top + 9.0, 3, 4), eye)
		draw_rect(Rect2(tilt + facing * 4.0 + 2.0, top + 9.0, 3, 4), eye)
	else:
		draw_arc(Vector2(tilt, top + 20.0), 7.0, 0.0, TAU, 16, Color(0.95, 0.9, 0.8), 2.0)

	var ratio := health / max_health
	draw_rect(Rect2(-18, top - 9.0, 36, 4), Color(0, 0, 0, 0.6))
	draw_rect(Rect2(-17, top - 8.0, 34.0 * ratio, 2), Color(0.95, 0.42, 0.42))


func _draw_warning(progress: float) -> void:
	var left := 0.0 if facing > 0.0 else -strike_reach
	draw_rect(Rect2(left, -4, strike_reach, 4), Color(1.0, 0.3, 0.25, 0.25))
	var filled := strike_reach * progress
	var fill_left := 0.0 if facing > 0.0 else -filled
	draw_rect(Rect2(fill_left, -4, filled, 4), Color(1.0, 0.35, 0.3, 0.85))
