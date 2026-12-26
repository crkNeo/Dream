class_name TdKeepsake
extends Node2D
## 主線傳奇裡需要計時或看得到的規則：大衣的影子、手電筒的圈、黃傘、外套、昨天的你。
## 由主角帶著走，沒穿就什麼都不做。每一種都畫得出來，關掉聲音也知道。

const COAT := preload("res://art/figures/steps.tres")
const UMBRELLA_ATLAS := "res://art/notes/atlas.tres"
const WARM := Color(1.0, 0.72, 0.36)
const COLD := Color(0.45, 0.4, 0.75)
## 昨天的你站在旁邊多遠，出現多久才揮、總共待多久。
const BESIDE := 24.0
const SWING_AT := 0.16
const SHADE_LIFE := 0.42

## 還沒扣完的睡意。
var debt := 0.0
## 影子和傘還要多久才能再用。
var shade_left := 0.0
var cover_left := 0.0
## 傘還會撐多久。
var open_left := 0.0
## 揮了幾下，滿 4 下昨天的你就出手。
var swings := 0
## 昨天的你要揮哪一段、朝哪裡、站在哪裡、帶著多少走路的力道。
var ghost_index := 0
var ghost_aim := Vector2.RIGHT
var ghost_at := Vector2.ZERO
var ghost_stride := 0.0

## 多久沒受傷、站著不動多久、燈泡還要多久才亮、放了幾次技能。
var calm_time := 0.0
var still_time := 0.0
var charge_left := 0.0
var casts := 0

var _lit_skill: Skill
var _hero: TdPlayer
var _drain := 0.0
var _ghost_time := INF
var _ghost: TdEcho.Shade
var _coat: Sprite2D
var _umbrella: Sprite2D


static func create(hero: TdPlayer) -> TdKeepsake:
	var keepsake := TdKeepsake.new()
	keepsake._hero = hero
	# 自己只畫地上的圈，要在紅色預告下面。影子和傘掛在主角身上。
	keepsake.z_index = -2
	return keepsake


## 傘的圖先讀好，第一次閃避才不會頓一下。
func _ready() -> void:
	if _total(&"cover") > 0.0:
		_make_umbrella()


func reset() -> void:
	calm()
	shade_left = 0.0
	cover_left = 0.0
	swings = 0
	calm_time = 0.0
	still_time = 0.0
	charge_left = 0.0
	casts = 0
	_lit_skill = null


## 夢停下來了：欠的不用還，傘收起來。
func calm() -> void:
	debt = 0.0
	open_left = 0.0
	_ghost_time = INF
	_drop_ghost()


## 每個畫面推進一次。回傳昨天的你是不是剛好該揮了。
func tick(delta: float) -> bool:
	shade_left = maxf(shade_left - delta, 0.0)
	cover_left = maxf(cover_left - delta, 0.0)
	open_left = maxf(open_left - delta, 0.0)
	charge_left = maxf(charge_left - delta, 0.0)
	calm_time += delta
	still_time = still_time + delta if _hero.move_direction == Vector2.ZERO else 0.0
	if calm_time >= Damage.REST_AFTER and _hero.is_alive():
		_hero.heal(_total(&"rest") * _hero.max_health * delta)
	if debt > 0.0:
		var paid := minf(_drain * delta, debt)
		debt -= paid
		# 慢慢扣的不會讓人驚醒，留最後一點。
		_hero.health = maxf(_hero.health - paid, minf(_hero.health, 1.0))
	var is_due := _ghost_time < SWING_AT and _ghost_time + delta >= SWING_AT
	_ghost_time += delta
	_show_ghost()
	_show_coat()
	_show_umbrella()
	queue_redraw()
	return is_due


## 這一下有沒有被傘或影子擋掉。way 是攻擊往哪裡打。回傳要說的話，沒擋到是空的。
func block(hit: HitInfo, way: Vector2) -> String:
	if open_left > 0.0 and (hit.is_around or way.dot(_hero.look) <= 0.0):
		open_left = 0.0
		return "傘擋下了"
	if is_shade_near():
		shade_left = Damage.SHADE_REST
		return "影子擋下了"
	return ""


## 大衣的影子已經張開手，下一次會替你擋。
func is_shade_near() -> bool:
	var line := _total(&"shade")
	return line > 0.0 and shade_left <= 0.0 and _hero.health <= _hero.max_health * line


## 閃避的那一刻把傘撐開。
func open() -> void:
	if _total(&"cover") > 0.0 and cover_left <= 0.0:
		cover_left = _total(&"cover")
		open_left = Damage.COVER_TIME


## 挨了一下，現在要扣多少。其他的之後慢慢扣。
func bear(amount: float) -> float:
	calm_time = 0.0
	var later := amount * _total(&"bear")
	if later <= 0.0:
		return amount
	debt += later
	_drain = debt / Damage.BEAR_TIME
	return amount - later


## 薰衣草和燈泡：睡意還多、站得住的時候，傷害多幾成。
func strength() -> float:
	var is_fresh := _hero.health >= _hero.max_health * Damage.FRESH_LINE
	var more := _total(&"fresh") if is_fresh else 0.0
	return 1.0 + more + (_total(&"steady") if still_time >= Damage.STEADY_AFTER else 0.0)


## 彩券：這一次的傷害幾倍。最多和最少差很多，平均多一成多。
func draw_luck() -> float:
	var most := _total(&"gamble")
	return 1.0 if most <= 0.0 else randf_range(1.0 - Damage.GAMBLE_LOSS, 1.0 + most)


## 分你一半的彩券：滿幾次就有一次不進冷卻。
func count_cast() -> bool:
	var need := int(_total(&"seventh"))
	casts = 0 if need <= 0 else (casts + 1) % need
	return need > 0 and casts == 0


## 沒換上去的燈泡：亮著的時候放的那一招整招都吃得到，打中才算用掉。
func glow_of(skill: Skill) -> float:
	var more := _total(&"charge")
	if more <= 0.0:
		return 1.0
	if charge_left <= 0.0:
		charge_left = Damage.CHARGE_REST
		_lit_skill = skill
	elif _lit_skill == skill and charge_left < Damage.CHARGE_REST - Damage.CHARGE_LAST:
		_lit_skill = null
	return 1.0 + more if _lit_skill == skill else 1.0


## 揮打打中了，少扣一點。
func ease() -> void:
	debt *= 1.0 - Damage.BEAR_EASE


## 離得近不近，直接傷害差多少。恐慌照原本的算。
func shine_on(enemy: TdActor, hit: HitInfo) -> void:
	var power := _total(&"near")
	if power <= 0.0:
		return
	var gap := enemy.ground.distance_to(_hero.ground) - enemy.radius
	var more := 1.0 + (power if gap <= Damage.NEAR_REACH else -power)
	hit.amount *= more
	hit.panic_power /= more


## 主角揮了一下。滿 4 下，昨天的你站到旁邊。
func count_swing(index: int, stride: float) -> void:
	if _total(&"again") <= 0.0:
		return
	swings += 1
	if swings < Damage.AGAIN_EVERY:
		return
	swings = 0
	ghost_index = index
	ghost_aim = _hero.aim
	ghost_stride = stride
	ghost_at = _hero.ground
	for side: float in [1.0, -1.0]:
		var spot := _hero.ground + ghost_aim.orthogonal() * BESIDE * side
		if _hero.map == null or _hero.map.fits(spot, _hero.wall_radius()):
			ghost_at = spot
			break
	_ghost_time = 0.0
	_drop_ghost()
	if _hero.figure != null:
		_ghost = TdEcho.Shade.new()
		_ghost.dress(_hero)
		_hero.get_parent().add_child(_ghost)
		_show_ghost()


## 左下角要寫的：哪一件、幾個字、現在能不能用。
func notes() -> Array[Array]:
	var found: Array[Array] = []
	if _hero.has_shoes:
		found.append([&"night_shoes", "+%d%%" % roundi(_hero.stride * 100.0), _hero.stride > 0.02])
	if _total(&"shade") > 0.0:
		found.append([&"night_shoes", _wait(shade_left), shade_left <= 0.0])
	if _total(&"cover") > 0.0:
		var words := "撐著" if open_left > 0.0 else _wait(cover_left)
		found.append([&"umbrella", words, open_left > 0.0 or cover_left <= 0.0])
	if _total(&"bear") > 0.0:
		found.append([&"coat", "-%d" % ceili(debt), debt > 0.0])
	if _total(&"again") > 0.0:
		found.append([&"uncut", "%d/%d" % [swings, Damage.AGAIN_EVERY], swings > 0])
	if _total(&"fresh") > 0.0:
		var is_fresh := strength() > 1.0
		found.append([&"lavender", "睡得飽" if is_fresh else "累了", is_fresh])
	if _total(&"rest") > 0.0:
		var left := Damage.REST_AFTER - calm_time
		found.append([&"lavender", "恢復中" if left <= 0.0 else "%d 秒" % ceili(left), left <= 0.0])
	if _total(&"gamble") > 0.0:
		found.append([&"slip", "重抽", true])
	if _total(&"seventh") > 0.0:
		found.append([&"slip", "%d/%d" % [casts, int(_total(&"seventh"))], casts > 0])
	if _total(&"charge") > 0.0:
		var is_lit := charge_left <= 0.0
		found.append([&"spare_bulb", "亮著" if is_lit else _wait(charge_left), is_lit])
	if _total(&"steady") > 0.0:
		var is_steady := still_time >= Damage.STEADY_AFTER
		found.append([&"spare_bulb", "站穩了" if is_steady else "走動中", is_steady])
	return found


func _total(stat: StringName) -> float:
	return _hero.talents.total(stat)


func _wait(left: float) -> String:
	return "可用" if left <= 0.0 else "%d 秒" % ceili(left)


# --- 畫面 -----------------------------------------------------------------


## 手電筒照得到的那一圈，畫在地上，不蓋過攻擊預告。
func _draw() -> void:
	if _total(&"near") <= 0.0 or _hero.is_hushed:
		return
	draw_set_transform_matrix(TdActor.GROUND_BASIS)
	draw_circle(Vector2.ZERO, Damage.NEAR_REACH, Color(WARM, 0.07))
	draw_arc(Vector2.ZERO, Damage.NEAR_REACH, 0.0, TAU, 48, Color(WARM, 0.4), 1.5)


## 快醒的時候，大衣的影子站在主角後面張開手；用掉就不見。
func _show_coat() -> void:
	var is_here := is_shade_near() and _hero.is_alive() and not _hero.is_hushed
	if _coat == null:
		if not is_here:
			return
		_coat = Sprite2D.new()
		_coat.texture = COAT.color
		_coat.centered = false
		_coat.region_enabled = true
		_coat.offset = -COAT.origin
		_coat.scale = Vector2.ONE * 0.8
		_coat.modulate = Color(COLD, 0.0)
		_hero.add_child(_coat)
		_hero.move_child(_coat, 0)
	_coat.modulate.a = move_toward(_coat.modulate.a, 0.75 if is_here else 0.0, 0.08)
	_coat.region_rect = COAT.region("bar", COAT.count("bar") - 1, FigureSheet.direction_of(_hero.look))


func _show_umbrella() -> void:
	if _umbrella == null:
		if open_left <= 0.0:
			return
		_make_umbrella()
	_umbrella.visible = open_left > 0.0
	if not _umbrella.is_inside_tree():
		return
	# 快收的時候閃，才知道要再閃避一次。
	_umbrella.modulate.a = 0.5 if open_left < 0.6 and fmod(open_left, 0.16) < 0.08 else 1.0
	var front := TdMap.to_screen(_hero.look * 15.0)
	_umbrella.position = (front + Vector2(0, -12)).round()
	_hero.move_child(_umbrella, 0 if front.y < 0.0 else -1)


func _make_umbrella() -> void:
	var atlas := load(UMBRELLA_ATLAS) as DreamAtlas
	var slice: Array = atlas.parts["king_umbrella_0"][0]
	_umbrella = Sprite2D.new()
	_umbrella.texture = atlas.albedo
	_umbrella.region_enabled = true
	_umbrella.region_rect = Rect2(slice[0], slice[1], slice[2], slice[3])
	_umbrella.centered = false
	_umbrella.offset = Vector2(slice[4], slice[5])
	_umbrella.scale = Vector2.ONE * 0.6
	_umbrella.visible = false
	_hero.add_child.call_deferred(_umbrella)


func _show_ghost() -> void:
	if not is_instance_valid(_ghost):
		return
	if _ghost_time >= SHADE_LIFE:
		_drop_ghost()
		return
	var pose := TdEcho.Pose.new()
	pose.spot = TdMap.to_screen(ghost_at).round()
	var action := "attack_%d" % (ghost_index + 1)
	var frame := _hero.sheet.frame_at(action, _ghost_time / SHADE_LIFE)
	pose.region = _hero.sheet.region(action, frame, FigureSheet.direction_of(ghost_aim))
	_ghost.copy(pose, 0.9 * minf((SHADE_LIFE - _ghost_time) * 8.0, 1.0))


func _drop_ghost() -> void:
	if is_instance_valid(_ghost):
		_ghost.queue_free()
	_ghost = null
