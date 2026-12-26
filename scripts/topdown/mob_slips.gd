class_name MobSlips
extends TdEnemy
## 便條紙群：繞著人飛，找機會撲上來貼在身上，讓人走得慢。揮打兩下，或過 4 秒，就會掉下來。

const LIFE := 26.0
const HARM := 4.0
const SPEED := 270.0
const NEAR := 88.0
const REACH := 128.0
const WAIT := 0.45
## 每一張慢掉幾成。
const SLOW := 0.22
const CLING_TIME := 4.0
const SHAKES := 2
## 同時最多幾張貼在身上，其他的繼續繞。
const MOST := 3
const CIRCLE_TIME := 1.1
const CIRCLE_GAP := 74.0
const ENEMIES := &"td_enemies"
const STUCK := &"td_slips_on"

## 正貼在誰身上。
var _host: TdPlayer
var _shakes := 0
var _side := 1.0


func _init() -> void:
	kind = Kind.LOCAL
	max_health = LIFE
	radius = 13.0
	move_speed = 132.0
	damage = HARM
	attack_range = NEAR
	charge_speed = SPEED
	strike_reach = REACH
	windup_time = WAIT
	strike_time = REACH / SPEED
	recover_time = 1.0
	tall = 46.0


func _exit_tree() -> void:
	_let_go()


func is_clinging() -> bool:
	return _host != null


func show_frame(new_action: String, progress: float) -> void:
	if is_clinging():
		super.show_frame("cling", _clock)
	else:
		super.show_frame(new_action, progress)


func _enter(next: State) -> void:
	super._enter(next)
	if next == State.DEAD:
		_let_go()


func _think(delta: float, player: TdPlayer) -> void:
	if not is_clinging():
		super._think(delta, player)
	elif state_time >= CLING_TIME or not _host.is_alive() or _host.is_hushed:
		_fall_off()
	else:
		_ride()


## 先繞幾圈再撲，一次只撲一張。身上已經貼滿時，剩下的一直繞。
func _approach(delta: float, target: TdActor) -> void:
	var offset := target.ground - ground
	var is_ready := state_time >= CIRCLE_TIME and _is_my_turn()
	var is_far := offset.length() > attack_range * 1.5 or not _has_wide_line(target.ground)
	if is_charmed() or is_far or (is_ready and target is TdPlayer):
		super._approach(delta, target)
		return
	aim = offset.normalized() if offset != Vector2.ZERO else aim
	var pull := clampf((offset.length() - CIRCLE_GAP) / 30.0, -1.0, 1.0)
	var step := (aim.orthogonal() * _side + aim * pull).normalized() * move_speed * delta
	var before := ground
	_walk_phase += step.length() / 34.0
	shift(step)
	if ground.distance_to(before) < step.length() * 0.5:
		_side = -_side


func _is_my_turn() -> bool:
	if get_tree().get_nodes_in_group(STUCK).size() >= MOST:
		return false
	return get_tree().get_nodes_in_group(ENEMIES).all(func(node: Node) -> bool:
		return not (node is MobSlips and (node as MobSlips).state in [State.WINDUP, State.STRIKE]))


func _strike(victim: TdActor, player: TdPlayer) -> void:
	var before := player.health
	super._strike(victim, player)
	if victim == player and player.health < before and player.is_alive():
		_cling(player)


## 貼上去。這段時間不能被瞄準，主角的揮打才不會一直轉向自己身上。
func _cling(player: TdPlayer) -> void:
	_host = player
	_shakes = 0
	_side = -1.0 + get_tree().get_nodes_in_group(STUCK).size()
	_host.swung.connect(_on_shaken)
	remove_from_group(ENEMIES)
	add_to_group(STUCK)
	_enter(State.RECOVER)
	_ride()


## 站在主角前面一點點，才畫得到他身上。每一張錯開。
func _ride() -> void:
	_knockback = Vector2.ZERO
	place(_host.ground + Vector2(1.0 + _side * 3.0, 1.0 - _side * 3.0))
	_host.drags[get_instance_id()] = Vector2(SLOW, 0.1)


func _on_shaken(_step: int) -> void:
	_shakes += 1
	if _shakes >= SHAKES:
		_fall_off()


## 掉到主角面前，趴一會兒才飛得起來。
func _fall_off() -> void:
	var host := _host
	_let_go()
	add_to_group(ENEMIES)
	_side = 1.0 if _side >= 0.0 else -1.0
	place(host.ground)
	shift(host.aim * 26.0)
	_enter(State.RECOVER)


func _let_go() -> void:
	if not is_clinging():
		return
	_host.swung.disconnect(_on_shaken)
	_host.drags.erase(get_instance_id())
	_host = null
	remove_from_group(STUCK)
