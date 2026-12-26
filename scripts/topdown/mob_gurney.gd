class_name MobGurney
extends TdEnemy
## 空輪床：直直衝很遠，撞到牆會彈一次。彈去哪裡先畫出來才走。
## 停下來時床是歪的，好一陣子起不來。

const LIFE := 105.0
const HARM := 14.0
const SPEED := 340.0
const REACH := 280.0
const NEAR := 200.0
const WAIT := 0.75
## 撞牆之後的預告是第一次的幾成。
const BOUNCE_SHARE := 0.68
## 彈出去的路至少要這麼長，不然就停下來。
const BOUNCE_LEAST := 56.0
const REST := 1.8
## 往前探這麼遠，看是哪一面牆擋住。
const PROBE := 14.0

var _has_bounced := false


func _init() -> void:
	kind = Kind.LOCAL
	max_health = LIFE
	radius = 17.0
	move_speed = 70.0
	damage = HARM
	attack_range = NEAR
	charge_speed = SPEED
	strike_reach = REACH
	windup_time = WAIT
	strike_time = REACH / SPEED
	recover_time = REST
	tall = 62.0


func show_frame(new_action: String, progress: float) -> void:
	if state == State.RECOVER:
		super.show_frame("tilt", state_time / recover_time)
	else:
		super.show_frame(new_action, progress)


func _enter(next: State) -> void:
	super._enter(next)
	if next == State.STRIKE:
		# 彈回來算另一下。
		_struck.clear()


func _approach(delta: float, target: TdActor) -> void:
	if _has_bounced:
		_has_bounced = false
		windup_time /= BOUNCE_SHARE
	super._approach(delta, target)


func _charge(delta: float) -> void:
	super._charge(delta)
	if state == State.RECOVER and not _has_bounced:
		_bounce()


## 像球一樣彈：被哪一面擋住，就反過來哪一邊。正對著牆角時原路退回。
func _bounce() -> void:
	var before := aim
	var way := aim
	if not map.fits(ground + Vector2(signf(aim.x) * PROBE, 0), wall_radius()):
		way.x = -way.x
	if not map.fits(ground + Vector2(0, signf(aim.y) * PROBE), wall_radius()):
		way.y = -way.y
	for option: Vector2 in [way, -before]:
		aim = option
		lane_length = _open_lane()
		if option != before and lane_length >= BOUNCE_LEAST:
			_has_bounced = true
			windup_time *= BOUNCE_SHARE
			_enter(State.WINDUP)
			return
	aim = before
