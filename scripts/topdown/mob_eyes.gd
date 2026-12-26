class_name MobEyes
extends TdEnemy
## 路邊的眼睛：在暗處慢慢靠近，只看得到兩點反光。被燈照到會僵住，然後低頭直直衝過去。
## 僵住的那一下就是預告；衝過頭會停很久。

const LIFE := 115.0
const HARM := 18.0
## 提燈照得到的距離。走進來就看得到牠，牠也看得到你。
const LIT := 126.0
const SPEED := 390.0
const REACH := 270.0
const WAIT := 1.2
const REST := 2.0
const FADE := 6.0
const SHINE := Color(0.86, 1.0, 0.72)
## 兩眼離中間多遠。
const EYE_GAP := 3.5

var _eyes := Node2D.new()


func _init() -> void:
	kind = Kind.LOCAL
	max_health = LIFE
	radius = 15.0
	move_speed = 62.0
	damage = HARM
	attack_range = LIT
	charge_speed = SPEED
	strike_reach = REACH
	windup_time = WAIT
	strike_time = REACH / SPEED
	recover_time = REST
	tall = 48.0
	_eyes.draw.connect(_draw_eyes)
	add_child(_eyes)


## 眼睛要畫在身體上面，所以圖穿好之後移到最上面。
func dress(new_sheet: FigureSheet, material_for_sheet: ShaderMaterial) -> void:
	super.dress(new_sheet, material_for_sheet)
	figure.self_modulate.a = 0.0
	move_child(_eyes, -1)


func tick(delta: float) -> void:
	super.tick(delta)
	figure.self_modulate.a = move_toward(figure.self_modulate.a, float(_is_lit()), delta * FADE)
	_eyes.queue_redraw()


## 看不看得到身體：在燈光裡、正在出手，或已經站在我這邊。
func _is_lit() -> bool:
	if not state in [State.SLEEP, State.APPROACH] or is_charmed():
		return true
	var hero := get_tree().get_first_node_in_group("td_player") as TdPlayer
	return hero != null and ground.distance_to(hero.ground) <= LIT \
		and map.has_sight(ground, hero.ground)


func _draw() -> void:
	if figure != null and figure.self_modulate.a > 0.4:
		super._draw()


## 轉過身也畫得到，不然牠從畫面下方靠近時沒有線索。偶爾眨一下。
func _draw_eyes() -> void:
	if not is_alive() or fmod(_clock, 3.4) < 0.12:
		return
	var middle := _mark_on_sheet()
	var side := TdMap.to_screen(aim.orthogonal()).normalized() * EYE_GAP
	# 側面時兩眼會疊在一起，至少隔兩點。
	side.x = maxf(absf(side.x), 2.0) * (1.0 if side.x >= 0.0 else -1.0)
	for eye: Vector2 in [middle + side, middle - side]:
		var at := eye.round()
		_eyes.draw_rect(Rect2(at - Vector2(2, 2), Vector2(4, 4)), Color(SHINE, 0.3))
		_eyes.draw_rect(Rect2(at - Vector2(1, 1), Vector2(2, 2)), SHINE)
