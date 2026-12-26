class_name MobRider
extends TdEnemy
## 站著的乘客：看著牠就完全不動，一轉開牠就很快靠過來。貼上來先預告，再重重一下。
## 轉回去會讓牠停在半路，但已經舉起手的那一下停不了；打牠會惹牠，有一陣子看著也沒用。

const LIFE := 95.0
const HARM := 18.0
## 比主角走路快，光用跑的甩不掉。
const SPEED := 200.0
const NEAR := 42.0
const REACH := 62.0
const HALF := 48.0
const WAIT := 0.65
const REST := 1.4
## 多遠以內看得到牠、偏多少還算面向牠。
const SEEN := 300.0
const FACING := 0.5
## 挨打之後多久不怕人看。單獨遇到時，不能光站著看就打完。
const PROVOKED := 1.4

var _is_watched := false
var _provoked_left := 0.0


func _init() -> void:
	kind = Kind.LOCAL
	max_health = LIFE
	radius = 11.0
	move_speed = SPEED
	damage = HARM
	attack_range = NEAR
	strike_reach = REACH
	strike_half_angle = deg_to_rad(HALF)
	windup_time = WAIT
	recover_time = REST
	tall = 80.0


## 被看著時連動作都停在那一格。
func show_frame(new_action: String, progress: float) -> void:
	if not (_is_watched and state == State.APPROACH):
		super.show_frame(new_action, progress)


func receive(hit: HitInfo, direction: Vector2) -> bool:
	if not super.receive(hit, direction):
		return false
	if hit.amount + hit.blocked > 0.0:
		_provoked_left = PROVOKED
	return true


func _approach(delta: float, target: TdActor) -> void:
	var hero := target as TdPlayer
	_provoked_left -= delta
	_is_watched = hero != null and _provoked_left <= 0.0 and _is_seen_by(hero)
	if not _is_watched:
		super._approach(delta, target)


## 身體朝著牠，或游標指著牠那邊，都算看著。
func _is_seen_by(hero: TdPlayer) -> bool:
	var offset := ground - hero.ground
	if offset.length() > SEEN or not map.has_sight(hero.ground, ground):
		return false
	var way := offset.normalized()
	return maxf(hero.look.dot(way), hero.aim.dot(way)) >= FACING
