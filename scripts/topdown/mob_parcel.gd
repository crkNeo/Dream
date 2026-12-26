class_name MobParcel
extends TdEnemy
## 沒人收的包裹：看起來就是一個箱子，偶爾動一下。走近才跳起來咬。
## 咬完退回去闔上，這時打牠只有一半；等牠再打開，或在牠嘴還沒闔上時打。

const LIFE := 115.0
const HARM := 15.0
## 走到多近會醒。離得太遠就又裝成箱子。
const WAKE := 62.0
const LEASH := 210.0
const NEAR := 46.0
const REACH := 66.0
const HALF := 38.0
const WAIT := 0.5
## 咬完嘴還開著多久，和闔上多久。
const OPEN_TIME := 0.7
const SHUT_TIME := 1.7
const SHUT_TAKEN := 0.5
const BACK_SPEED := 46.0
## 裝成箱子時隔多久動一下。
const TWITCH := 2.6
const CARD := Color(0.86, 0.66, 0.42)

## 保險箱引來的不裝睡，不然看起來像箱子，永遠打不完。
var naps := true

var _twitch_left := TWITCH


func _init() -> void:
	kind = Kind.LOCAL
	max_health = LIFE
	radius = 13.0
	move_speed = 80.0
	damage = HARM
	attack_range = NEAR
	strike_reach = REACH
	strike_half_angle = deg_to_rad(HALF)
	windup_time = WAIT
	recover_time = OPEN_TIME + SHUT_TIME
	tall = 36.0


## 蓋子闔著。
func is_shut() -> bool:
	return state == State.SLEEP or (state == State.RECOVER and state_time >= OPEN_TIME)


func show_frame(new_action: String, progress: float) -> void:
	if is_shut():
		super.show_frame("shut", _clock * 0.4)
	else:
		super.show_frame(new_action, progress)


## 裝成箱子時沒有防備，先動手的打得到全部。
func receive(hit: HitInfo, direction: Vector2) -> bool:
	if state == State.RECOVER and is_shut():
		hit.amount *= SHUT_TAKEN
		hit.knockback = 0.0
		shine(CARD)
	return super.receive(hit, direction)


func _can_be_staggered() -> bool:
	return super._can_be_staggered() and not (state == State.RECOVER and is_shut())


func _think(delta: float, player: TdPlayer) -> void:
	var gap := ground.distance_to(player.ground)
	if state == State.SLEEP:
		_twitch_left -= delta
		if _twitch_left <= 0.0:
			_twitch_left = TWITCH
			squash(Vector2(0.07, -0.09))
		if gap < WAKE and player.is_alive() and map.has_sight(ground, player.ground):
			_enter(State.APPROACH)
	elif state == State.APPROACH and naps and gap > LEASH and not is_charmed():
		_enter(State.SLEEP)
	else:
		super._think(delta, player)
		if state == State.RECOVER and not is_shut():
			shift(-aim * BACK_SPEED * delta)
