class_name TdCounter
extends TdFind
## 沒有人的櫃台：桌上兩樣東西，拿一樣就要當掉一樣，只算這一場。站在哪一邊就是看哪一樣。

const RING_TIME := 0.35
const GONE_TIME := 1.2
## 有東西追著你的時候不做生意，才不會邊挨打邊讀字。
const DANGER := 230.0

## 兩個墊子的位置，從櫃台腳底算起的像素。
const PADS: Array[Vector2] = [Vector2(-56, -32), Vector2(57, -42)]

var offers: Array[RunBoon] = []
var is_open := true

var _time := 0.0
var _wares: Wares


## 檯面兩端墊子上飄著的兩樣東西。站到哪一邊，那一樣就更亮、更高。
class Wares extends Node2D:
	var counter: TdCounter
	var shown: Array[float] = [0.0, 0.0]
	var clock := 0.0

	func _init(host: TdCounter) -> void:
		counter = host
		z_index = 1

	func _process(delta: float) -> void:
		clock += delta
		var player := counter.room.player
		var is_near := player.ground.distance_to(counter.ground) <= counter.reach
		for index: int in 2:
			var is_picked := is_near and counter.side() == index and counter.is_open
			shown[index] = move_toward(shown[index], float(is_picked), delta * 5.0)
		visible = counter.is_open
		queue_redraw()

	func _draw() -> void:
		for index: int in 2:
			var deal := counter.offers[index]
			var lift := 10.0 + 6.0 * shown[index] + roundf(sin(clock * 2.0 + index * 2.0) * 2.0)
			var at: Vector2 = PADS[index] - Vector2(0, lift + 13.0)
			var light := 0.7 + 0.3 * shown[index]
			for ring: int in 4:
				var wide := 19.0 - ring * 3.0 + 5.0 * shown[index]
				draw_circle(at, wide, Color(deal.tint, 0.06 + 0.07 * shown[index]))
			if deal.support != null:
				HudArt.jar(self, at - Vector2(10, 13), deal.tint, light)
			else:
				var glow := deal.tint.lerp(Color.WHITE, 0.2) * Color(light, light, light)
				HudArt.put(self, &"shard_big", at - Vector2(13, 15), glow)
			for spark: int in 5:
				var turn := clock * 1.4 + TAU * spark / 5.0
				var dot := at + Vector2(cos(turn) * 16.0, sin(turn) * 6.0)
				draw_rect(Rect2(dot.round(), Vector2.ONE), Color(1, 1, 1, 0.5 + 0.5 * shown[index]))


func look() -> StringName:
	return &"counter"


func _pick() -> void:
	tint = Color(0.55, 0.95, 0.66)
	# 櫃台很長，站在兩端也要搆得到。
	reach = 72.0


func _make_aura() -> TdAura:
	var made := TdAura.create(tint, 74.0, 150.0)
	made.set_cracks(0.0)
	made.bit_size = 0.0
	# 太亮會把招牌和格柵洗白。
	made.wanted = 0.55
	return made


func _stock() -> void:
	var rules := TdFinds.RULES
	offers = [_loan(), rules.deals[dice.randi() % rules.deals.size()]]
	if dice.randf() < 0.5:
		offers.reverse()
	_wares = Wares.new(self)
	add_child(_wares)


## 一顆輔助，接在一招還沒有它的技能上。
func _loan() -> RunBoon:
	var hero := room.player
	var pairs: Array[Array] = []
	for gem: SupportData in TdFinds.RULES.lent:
		for skill: Skill in hero.skills:
			if gem not in hero.links_of(skill.data.id).all:
				pairs.append([gem, skill.data])
	if pairs.is_empty():
		return TdFinds.RULES.deals[dice.randi() % TdFinds.RULES.deals.size()]
	var pick := pairs[dice.randi() % pairs.size()]
	var price: Dictionary[StringName, float] = {&"sleep": -TdFinds.RULES.lend_price}
	return RunBoon.lend(pick[0] as SupportData, pick[1] as SkillData, price)


func is_waiting() -> bool:
	return is_open


func refusal() -> String:
	for foe: TdActor in room.player.living_enemies():
		var enemy := foe as TdEnemy
		if enemy.state != TdEnemy.State.SLEEP and enemy.ground.distance_to(ground) < DANGER:
			return "有東西追著你，等一下再談"
	return ""


## 站在櫃台左邊是 0，右邊是 1。
func side() -> int:
	return int(room.player.position.x > position.x)


func title() -> String:
	return "沒有人的櫃台"


func brief() -> String:
	return "拿一樣，當掉一樣，只算這一場。不拿也可以"


func use() -> void:
	Sounds.play(&"counter_deal")
	room.finds.gain(offers[side()])
	is_open = false
	_time = 0.0
	room.lights.flash(ground, tint, 150.0, 2.4, 0.4)


func advance(delta: float) -> void:
	super.advance(delta)
	_time += delta
	if is_open:
		var is_near := room.player.ground.distance_to(ground) < reach * 2.0
		loop_frame("lit" if is_near else "idle")
	elif _time < RING_TIME:
		show_frame("ring", _time / RING_TIME)
	else:
		show_frame("gone", minf((_time - RING_TIME) / GONE_TIME, 1.0))
