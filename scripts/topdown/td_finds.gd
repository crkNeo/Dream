class_name TdFinds
extends Node
## 一張地圖上的隨機事件放在哪裡，和這一場拿到了哪些強化。
## 強化帶得進王的場地，醒了就沒有，不會存檔。

const RULES := preload("res://data/finds.tres")
## 多近才算遇到，差不多是半個畫面。
const MEET_RANGE := 260.0

var room: TdRoom
var all: Array[TdFind] = []
var boons: Array[RunBoon] = []
## 剛拿到哪一樣、多久以前，畫面用。
var newest: RunBoon
var newest_age := INF
## 第一次遇到這張地圖自己的怪多久了，用來跳名稱。
var met_age := INF

## 還沒加強化之前的能力。
var _plain: Talents


static func create(host: TdRoom) -> TdFinds:
	var finds := TdFinds.new()
	finds.room = host
	return finds


func _process(delta: float) -> void:
	newest_age += delta
	met_age += delta
	_meet()


## 第一次有專屬的怪醒著靠近，就跳出牠的名字和一句提示。裝成箱子的還沒醒，不會先說破。
func _meet() -> void:
	var kind := room.theme.mob if room.theme != null else &""
	if kind == &"" or kind in Story.met or room.is_building:
		return
	for enemy: TdEnemy in room.enemies():
		if enemy.kind != TdEnemy.Kind.LOCAL or enemy.state == TdEnemy.State.SLEEP:
			continue
		if enemy.ground.distance_to(room.player.ground) < MEET_RANGE:
			Story.met.append(kind)
			met_age = 0.0
			return


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("interact") or event.is_echo() or room.player.scripted:
		return
	var find := near()
	if find != null and find.refusal() == "":
		find.use()
		get_viewport().set_input_as_handled()


## 手搆得到、還有事可做的那一個。
func near() -> TdFind:
	if room.is_building or room.finished or not room.player.is_alive():
		return null
	for find: TdFind in all:
		if find.is_waiting() and find.ground.distance_to(room.player.ground) <= find.reach:
			return find
	return null


## 換了一張地圖。王的場地沒有隨機事件，但拿到的還在。
func scatter(layout: DreamLayout, map_seed: int) -> void:
	all.clear()
	if layout.pack_cells.is_empty():
		return
	forget()
	if room.director != null or (room.story != null and not is_allowed(room.job, Story.night)):
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([map_seed, "finds"])
	var count := RULES.least + int(rng.randf() < RULES.extra_rate)
	var kinds: Array[GDScript] = [TdSafe, TdTrapped, TdCounter]
	for cell: Vector2i in _spots(layout, rng, mini(count, kinds.size())):
		var kind: GDScript = kinds.pop_at(rng.randi() % kinds.size())
		var find := kind.new() as TdFind
		# 內容跟著單子走，驚醒重進也不會洗出更好的。
		find.settle_in(room, cell, room.job.map_seed if room.story != null else map_seed)
		all.append(find)


## 第一晚只教打和選，最後走回家的路上不該有這些。
static func is_allowed(job: Commission, night: int) -> bool:
	return not (job.is_main and night == 1) and job.client_id != TdHome.BROTHER


## 挑空曠、繞路、彼此離得遠的格子。
func _spots(layout: DreamLayout, rng: RandomNumberGenerator, count: int) -> Array[Vector2i]:
	var map := room.map
	var from_exit: Dictionary[Vector2i, int] = {}
	map.update_distance(TdMap.cell_center(map.exit_cell))
	for y: int in map.size.y:
		for x: int in map.size.x:
			from_exit[Vector2i(x, y)] = map.distance_at(Vector2i(x, y))
	map.update_distance(TdMap.cell_center(map.start_cell))
	var whole := from_exit[map.start_cell]
	var scores: Dictionary[Vector2i, float] = {}
	for cell: Vector2i in from_exit:
		var walked := map.distance_at(cell)
		if walked < RULES.far_from_ends or from_exit[cell] < RULES.far_from_ends:
			continue
		if not _is_roomy(cell, layout):
			continue
		var detour := walked + from_exit[cell] - whole
		scores[cell] = float(mini(detour, RULES.detour)) + rng.randf() * 3.0
		if _is_covered(cell):
			scores[cell] -= 20.0
	var order := scores.keys()
	order.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return scores[a] > scores[b])
	var found: Array[Vector2i] = []
	for cell: Vector2i in order:
		if found.size() >= count:
			break
		if found.all(func(other: Vector2i) -> bool:
			return Vector2(cell - other).length() >= RULES.far_apart):
			found.append(cell)
	return found


## 周圍一圈都是地，擋住一格也不會把路切斷。
func _is_roomy(cell: Vector2i, layout: DreamLayout) -> bool:
	if not room.map.is_walkable(cell):
		return false
	for side: Vector2i in DreamLayout.RING:
		if not room.map.is_walkable(cell + side) or cell + side in layout.shard_cells:
			return false
	# 怪群散開來站，太近會有怪站進被擋住的這一格。
	for pack: Vector2i in layout.pack_cells + [layout.guard_cell]:
		if maxi(absi(cell.x - pack.x), absi(cell.y - pack.y)) < RULES.far_from_packs:
			return false
	return cell not in layout.shard_cells


## 前面有房子擋著，走近了才看得到。
func _is_covered(cell: Vector2i) -> bool:
	for step: int in range(2, 5):
		for side: Vector2i in [Vector2i(step, step), Vector2i(step, step - 1), Vector2i(step - 1, step)]:
			if room.map.type_at(cell + side) in [DreamLayout.BUILDING, DreamLayout.TREE]:
				return true
	return false


## 叫出一隻已經醒著的。不掉裝備，不然會變成刷怪的地方。
func wake(at: Vector2, kind: TdEnemy.Kind) -> TdEnemy:
	var foe := room.spawn_enemy(at, kind)
	if foe is MobParcel:
		(foe as MobParcel).naps = false
	foe._enter(TdEnemy.State.APPROACH)
	room.effects.ink(at, 14.0, 10)
	return foe


## 終點就是起點：怪都收走了，還沒打完的保險箱重新鎖上。
func go_round() -> void:
	for find: TdFind in all:
		if find is TdSafe:
			(find as TdSafe).lock_again()


## 站在還沒拿的櫃台前。讀字的時候，夢的規則和追著走的人都停下來等。
func is_reading() -> bool:
	return near() is TdCounter


## 燈光：還沒動過的都亮著，暗處也找得到。
func lamps(view: Vector2) -> Array[DreamLamp]:
	var found: Array[DreamLamp] = []
	for find: TdFind in all:
		if find.is_waiting() and find.position.distance_to(view) < 460.0:
			found.append(find.lamp())
	return found


# ---- 強化 ----


func gain(boon: RunBoon) -> void:
	var hero := room.player
	if not hero.is_alive():
		# 他先倒下，怪才被燒死：不給，也不能把倒下的人補回血。
		return
	if boons.is_empty():
		_plain = hero.talents
	boons.append(boon)
	newest = boon
	newest_age = 0.0
	_celebrate(boon.tint)
	hero.talents = hero.talents.with(boon.stats)
	_fit_sleep(boon.stats.get(&"sleep", 0.0) as float)
	if boon.support != null:
		var links: SupportSet = hero.links.get_or_add(boon.skill.id, SupportSet.new())
		links.scale = maxf(links.scale, 1.0 + Damage.SUPPORT_STEP * hero.talents.total(&"support"))
		links.add(boon.support)


## 光往身上收進去，看得出是自己變強了。
func _celebrate(tint: Color) -> void:
	var at := room.player.ground
	var tones: Array[Color] = [tint.lerp(Color.WHITE, 0.7), tint, tint.darkened(0.6)]
	room.effects.burst(at, 110.0, 0.7).wear(tones).shape(TdBurst.Style.SPLASH).pull_in()
	room.effects.spray(at, TdSpray.Kind.STAR, 28, tones)
	room.effects.flare(at, Vector2.ZERO, 46.0, tint, true, 26.0)
	room.lights.flash(at, tint, 170.0, 2.8, 0.7)
	room.player.shine(tint)


## 上限變多就一起補上，變少就只退到上限，不會因為當掉睡意而驚醒。
func _fit_sleep(more: float) -> void:
	var hero := room.player
	hero.max_health = maxf(hero.tuning.max_sleep + hero.talents.sleep(), 1.0)
	if hero.is_alive():
		hero.health = clampf(hero.health + maxf(more, 0.0), 1.0, hero.max_health)


## 換一張地圖就還原。委託裡只有驚醒會換，那時整個場景重來，所以只有試跑用得到。
func forget() -> void:
	if boons.is_empty():
		return
	room.player.talents = _plain
	for boon: RunBoon in boons:
		if boon.support != null:
			room.player.links_of(boon.skill.id).all.erase(boon.support)
	boons.clear()
	newest = null
	_fit_sleep(0.0)
