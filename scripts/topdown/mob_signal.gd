class_name MobSignal
extends TdEnemy
## 紅燈：走近就亮燈停住，要圈裡的人也停。燈滅的那一刻還在走，會痛，還會走得慢一陣子。
## 站住就沒事，出了圈也沒事。這一招不是要人跑開，所以不用紅色，畫成一格一格熄掉的琥珀色圈。
## 接著亮「行」，用燈箱往前砸一下，這是平常的紅色預告，要走開。停和行輪流來，單獨遇到也有得打。

const LIFE := 80.0
const HARM := 10.0
## 圈多大，和走到多近才亮燈。圈比較大，不能靠後退一步躲掉。
const REACH := 96.0
const NEAR := 72.0
const WAIT := 1.0
const REST := 1.3
## 砸的那一下：多遠會砸、砸多遠、半角、預告多久。追不上就算了，重新亮燈。
const SLAM_NEAR := 42.0
const SLAM_REACH := 60.0
const SLAM_HALF := 40.0
const SLAM_WAIT := 0.55
const GIVE_UP := 2.2
## 被抓到之後慢掉幾成、多久。
const SLOW := 0.4
const SLOW_TIME := 2.0
## 燈滅之後亮這麼久的「行」，看得出可以動了。
const GO_TIME := 0.7
const DASHES := 16
const AMBER := Color(1.0, 0.74, 0.16)
const PINK := Color(1.0, 0.6, 0.9)
const GREEN := Color(0.5, 1.0, 0.72)
const PLATE := Color(0.06, 0.05, 0.11, 0.92)

## 這一次是停還是砸。
var _is_stop := true
var _has_slammed := false
var _zone := Node2D.new()
var _board := Node2D.new()


func _init() -> void:
	kind = Kind.LOCAL
	max_health = LIFE
	radius = 11.0
	move_speed = 88.0
	damage = HARM
	attack_range = NEAR
	strike_reach = SLAM_REACH
	strike_half_angle = deg_to_rad(SLAM_HALF)
	windup_time = WAIT
	recover_time = REST
	tall = 64.0
	_zone.z_index = -1
	_board.z_index = 5
	_zone.draw.connect(_draw_zone)
	_board.draw.connect(_draw_board)
	add_child(_zone)
	add_child(_board)


func tick(delta: float) -> void:
	super.tick(delta)
	_zone.queue_redraw()
	_board.queue_redraw()


## 只有砸的那一下是紅色。
func is_warning() -> bool:
	return not _is_stop and super.is_warning()


func _enter(next: State) -> void:
	super._enter(next)
	if next == State.WINDUP and _is_stop:
		_host_room().lights.flash(ground, _tint(), 150.0, 1.4, WAIT)


## 砸的預告比較短。
func _pace() -> float:
	var is_quick := state == State.WINDUP and not _is_stop
	return super._pace() * (WAIT / SLAM_WAIT if is_quick else 1.0)


func _think(delta: float, player: TdPlayer) -> void:
	if state != State.WINDUP or not _is_stop:
		super._think(delta, player)
	elif state_time >= windup_time:
		_enter(State.RECOVER)
		_struck.clear()
		_try_strike(player)
		_is_stop = false
	if state == State.STRIKE:
		_has_slammed = true
	elif _has_slammed or (state == State.APPROACH and state_time > GIVE_UP):
		_has_slammed = false
		_is_stop = true


func _approach(delta: float, target: TdActor) -> void:
	attack_range = NEAR if _is_stop else SLAM_NEAR
	super._approach(delta, target)


## 主角要正在走才算。揮打、放招、被推開都不算，站著打是可以的。同伴看不懂燈號，一律算。
func _reaches(victim: TdActor) -> bool:
	if not _is_stop:
		return super._reaches(victim)
	if ground.distance_to(victim.ground) > REACH or not map.has_sight(ground, victim.ground):
		return false
	var hero := victim as TdPlayer
	if hero == null or hero.state == TdPlayer.State.DODGE:
		return true
	return hero.state == TdPlayer.State.FREE and hero.move_direction != Vector2.ZERO


func _strike(victim: TdActor, player: TdPlayer) -> void:
	aim = (victim.ground - ground).normalized() if victim.ground != ground else aim
	var before := player.health
	super._strike(victim, player)
	if _is_stop and player.health < before:
		player.drags[get_instance_id()] = Vector2(SLOW, SLOW_TIME)


# --- 畫面 -----------------------------------------------------------------


func _tint() -> Color:
	return PINK if is_charmed() else AMBER


## 一圈粗虛線，照著剩下的時間一格一格熄掉。
func _draw_zone() -> void:
	if state != State.WINDUP or not _is_stop:
		return
	var left := ceili(DASHES * (1.0 - state_time / windup_time))
	_zone.draw_set_transform_matrix(GROUND_BASIS)
	_zone.draw_circle(Vector2.ZERO, REACH, Color(_tint(), 0.08))
	for index: int in DASHES:
		var from := TAU * index / DASHES
		var to := from + TAU / DASHES * 0.62
		var tint := _tint() if index < left else Color(_tint(), 0.22)
		_zone.draw_arc(Vector2.ZERO, REACH, from, to, 6, Color(0, 0, 0, 0.45), 6.0)
		_zone.draw_arc(Vector2.ZERO, REACH, from, to, 6, tint, 3.5)


func _draw_board() -> void:
	var is_go := not _is_stop and state == State.RECOVER and state_time < GO_TIME
	if not is_go and (state != State.WINDUP or not _is_stop):
		return
	var tint := GREEN if is_go else _tint()
	var box := Rect2(-14, -tall - 42, 28, 28)
	_board.draw_rect(box, PLATE)
	_board.draw_rect(box, tint, false, 2.0)
	_board.draw_string(
		ThemeDB.fallback_font, box.position + Vector2(0, 22), "行" if is_go else "停",
		HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 20, tint
	)
