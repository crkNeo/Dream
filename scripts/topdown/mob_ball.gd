class_name MobBall
extends TdEnemy
## 開獎球：滾過來，頭上的數字 3、2、1 往下數。挨打或過 2 秒就少一。
## 歸零先閃一下再炸，誰站在旁邊都會痛。揮打會把牠打飛，可以打回去炸別人；先打壞就不會炸。

const LIFE := 88.0
const HARM := 18.0
## 炸到同伴，是主角武器的幾倍。
const KIN_POWER := 3.0
const REACH := 66.0
const START := 3
const BEAT := 2.0
const WAIT := 0.6
## 幾乎同時的好幾下只算一下。
const BEAT_GAP := 0.12
## 被打飛的力道：先加這麼多，再乘這麼多倍。
const FLY := 160.0
const FLY_MORE := 1.6
const CLOSE := 28.0

var number := START

var _beat_left := BEAT
var _beat_rest := 0.0
var _label := Node2D.new()


func _init() -> void:
	kind = Kind.LOCAL
	max_health = LIFE
	radius = 14.0
	move_speed = 104.0
	damage = HARM
	# 不出手，只等數字歸零。
	attack_range = 0.0
	strike_reach = REACH
	strike_half_angle = PI
	windup_time = WAIT
	tall = 34.0
	_label.z_index = 2
	_label.draw.connect(_draw_number)
	add_child(_label)


func tick(delta: float) -> void:
	_beat_rest = maxf(_beat_rest - delta, 0.0)
	super.tick(delta)
	_label.queue_redraw()


func show_frame(new_action: String, progress: float) -> void:
	if state == State.WINDUP:
		super.show_frame("blink", state_time * 3.0)
	else:
		super.show_frame(new_action, progress)


func receive(hit: HitInfo, direction: Vector2) -> bool:
	if hit.amount > 0.0:
		hit.knockback = FLY + hit.knockback * FLY_MORE
	if not super.receive(hit, direction):
		return false
	if is_alive() and hit.amount + hit.blocked > 0.0 and _beat_rest <= 0.0:
		_beat_rest = BEAT_GAP
		_count_down()
	return true


## 打不斷。數到零就是要炸。
func _can_be_staggered() -> bool:
	return false


func _count_down() -> void:
	number = maxi(number - 1, 0)
	_beat_left = BEAT
	squash(Vector2(0.14, -0.12))
	if number == 0 and state != State.WINDUP:
		_enter(State.WINDUP)


func _think(delta: float, player: TdPlayer) -> void:
	if state == State.WINDUP:
		if state_time >= windup_time:
			_blow(player)
		return
	super._think(delta, player)
	if state != State.APPROACH:
		return
	_beat_left -= delta
	# 閃到一半倒戈或回神，會從頭再閃一次。
	if _beat_left <= 0.0 or number == 0:
		_count_down()


func _approach(delta: float, target: TdActor) -> void:
	_is_waiting = ground.distance_to(target.ground) <= CLOSE
	if not _is_waiting:
		super._approach(delta, target)


## 炸開，自己也沒了。倒戈的不傷主角，其他人都算。
func _blow(player: TdPlayer) -> void:
	var near: Array[TdActor] = player.living_enemies()
	near.erase(self)
	if not is_charmed():
		near.append(player)
	for victim: TdActor in near:
		var offset := victim.ground - ground
		if offset.length() > REACH + victim.radius * 0.4:
			continue
		if not map.has_sight(ground, victim.ground):
			continue
		var push := offset.normalized() if offset != Vector2.ZERO else aim
		var hit := HitInfo.new()
		hit.is_around = true
		hit.amount = damage
		hit.knockback = 220.0
		if victim is TdEnemy:
			hit.amount = Damage.base_amount(player.weapon(), KIN_POWER)
			hit.staggers = true
		if victim.receive(hit, push) and victim is TdEnemy:
			struck_kin.emit(victim as TdEnemy, hit, push)
	player.blasted.emit(ground, REACH)
	Feel.shake(4.0)
	health = 0.0
	_enter(State.DEAD)
	defeated.emit()


# --- 畫面 -----------------------------------------------------------------


func draw_sector(on: CanvasItem, to_radius: float, _half: float, part: float) -> void:
	super.draw_sector(on, to_radius, PI, part)


## 圖上的數字滾到背後就看不到，所以頭上另外掛一個，一直看得到。越接近零越大。
func _draw_number() -> void:
	if not is_alive() or state == State.SLEEP:
		return
	var is_last := state == State.WINDUP
	var tint := Color(1.0, 0.95, 0.8)
	if is_last:
		tint = TdHazard.EDGE if fmod(state_time, 0.16) < 0.08 else Color.WHITE
	var size := 26 if is_last else 22 - number * 2
	var font := ThemeDB.fallback_font
	var at := Vector2(-20, -tall - 18)
	var words := str(number)
	_label.draw_string_outline(
		font, at, words, HORIZONTAL_ALIGNMENT_CENTER, 40, size, 6, Color(0.05, 0.03, 0.1)
	)
	_label.draw_string(font, at, words, HORIZONTAL_ALIGNMENT_CENTER, 40, size, tint)
