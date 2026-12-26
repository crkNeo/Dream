class_name TdRoom
extends Node2D
## 斜俯視測試：一張小地圖，打倒守門的敵人後從門離開。

signal enemy_fell(enemy: TdEnemy)

const REPATH_TIME := 0.25
const BUILD_BUDGET_MS := 8
## 恐慌能傳多遠。
const SPREAD_REACH := 96.0
const MAX_THREADS := 5
## 隔多久以內的命中算同一個數字。
const MERGE_TIME := 0.12
## 怪的輪廓邊光。
const ENEMY_EDGE := Vector3(0.13, 0.08, 0.3)
## 王比較高大，邊光亮一點才不會融進夜色。
const BOSS_EDGE := Vector3(0.42, 0.2, 0.6)
## 手電筒全暗時，邊光變成幾倍。
const DARK_EDGE := 3.0
## 追擊時主角的描邊。
const CHASE_EDGE := Vector3(0.75, 0.22, 1.0)
const HERO := preload("res://art/figures/hero.tres")
const BURST := preload("res://data/supports/burst.tres")
const STEPS := preload("res://art/figures/steps.tres")

@export var first_seed := 0
## data/dreams/ 裡的資料夾名稱。用到才載入，不會把每張地圖的圖都放進記憶體。
@export var places: Array[StringName] = [&"chased"]

var shards := 0
## 這張地圖撿了幾件裝備。
var gear_found := 0
var kills := 0
var elapsed := 0.0
var finished := false
var is_building := false
## 正在王的場地。
var is_arena := false
var boss: TdBoss
var has_failed := false
var dream_index := 0
var theme: DreamTheme
var guard: TdEnemy
## 接了委託才有。直接開這個場景就是測試用的跑圖。
var story: TdStory
## 開場才有：由它決定鏡頭、王和什麼時候結束。
var director: TdDirector
## 這張單子的階級和詞綴。沒接委託就是最普通的一張。
var job := Commission.new()
var markers: Array[TdMarker] = []
## 主角放出去、會留在場上一陣子的東西。
var casts: Array[GDScript] = [
	TdPool, TdBulb, TdWhisper, TdTicket, TdBell, TdStamp, TdBlast, TdAlarm, TdRideBus, TdDraw,
]
var exit_marker: TdMarker
## 夢的規則「終點就是起點」，沒有這條就是空的。
var loop: TdLoop
## 隨機事件，和這一場的強化。
var finds := TdFinds.create(self)

var _map_seed := 0
## 現在有多黑，只有沒有燈的路用得到。
var _gloom := 0.0
## 這張地圖撿過幾次碎屑。
var _picked := 0
## 穿著傳奇會換樣子。
var _look: FigureSheet = HERO
var _loot: Array[TdLoot] = []
var _packs: TdPacks
var _build_token := 0
var _failures := 0
var _camera_at := Vector2.ZERO
var _repath_left := 0.0
var _down_time := 0.0
var _jolt := 0.0
var _veil := 0.0
var _next_refusal := 0.0
## 離下次忘掉，或想起來，還有幾秒。
var _forget_left := 0.0
var _forget_turn := 0
var _hit_labels: Dictionary[int, FloatingText] = {}

@onready var map: TdMap = $Map
@onready var world: Node2D = $World
@onready var player: TdPlayer = $World/Player
@onready var camera: Camera2D = $Camera
@onready var hud: TdHud = $Ui/Hud
@onready var lights: DreamLights = $Lights
@onready var fog: DreamFog = $Fog
@onready var effects: TdEffects = $Effects
@onready var post: CanvasLayer = $Post


## 主角的技能要在他準備好之前決定。
func _enter_tree() -> void:
	if not Story.is_dreaming():
		return
	job = Story.job
	places = [job.place]
	var hero := get_node("World/Player") as TdPlayer
	hero.talents = Story.talents.with(Gear.totals())
	hero.has_shoes = hero.talents.total(&"stride") > 0.0
	hero.links = Links.sets(hero.talents.total(&"support"))
	hero.powers = Gear.powers(hero.talents)
	hero.tuning = hero.tuning.duplicate() as PlayerTuning
	hero.tuning.weapon_damage += hero.talents.total(&"weapon")
	_look = Gear.look()
	# 場景裡的 loadout 和 bench 是測試用的。委託中照架子上裝的，不能用 Tab 換。
	hero.loadout = Links.loadout()
	# 只算這趟用得到的：裝在按鍵上，或由觸發輔助放。
	hero.branded = Shelf.branded().filter(
		func(id: StringName) -> bool:
			return id in Story.equipped or Links.aimed_by(id) != null
	)
	hero.bench = []


func _ready() -> void:
	hud.room = self
	add_child(finds)
	fog.material = lights.fog_material
	lights.set_enabled(true)
	effects.world = world
	effects.lights = lights
	effects.map = map
	player.swung.connect(_on_player_swung)
	player.map = map
	player.damaged.connect(_on_player_damaged)
	player.defeated.connect(_drop_casts)
	player.dodged_attack.connect(func() -> void: _pop(player, "閃過", Color(0.5, 0.95, 0.8), 12))
	player.attack_landed.connect(_on_attack_landed)
	player.skill_used.connect(_on_skill_used)
	player.skill_released.connect(_on_skill_released)
	player.skill_refused.connect(_on_skill_refused)
	player.shadow_grabbed.connect(func(enemy: TdEnemy) -> void: effects.fear.grab(enemy.ground))
	player.chase_finished.connect(_on_chase_finished)
	player.whisper_begun.connect(_on_whisper_begun)
	player.whispered.connect(effects.love.whisper)
	player.hopped.connect(_on_player_hopped)
	player.bulb_broke.connect(effects.fear.chip)
	player.ticket_stuck.connect(effects.pawn.stick)
	player.ticket_lost.connect(effects.pawn.flutter)
	player.tickets_torn.connect(effects.pawn.tear)
	player.bell_rung.connect(_on_bell_rung)
	player.stamp_landed.connect(_on_stamp_landed)
	player.alarm_shook.connect(_on_alarm_shook)
	player.covered.connect(func(by: TdEnemy) -> void: _say(by, "替你擋下", Color(0.72, 1.0, 0.8)))
	player.guarded.connect(func(to: String) -> void: _pop(player, to, Color(0.72, 1.0, 0.8), 13))
	player.blasted.connect(effects.pawn.blast)
	player.shocked.connect(effects.pawn.ring.bind(true))
	if Story.is_dreaming():
		story = TdStory.new(self)
		add_child(story)
		story.begin()
	elif director == null:
		build(first_seed if first_seed != 0 else randi())


func theme_now() -> DreamTheme:
	return load("res://data/dreams/%s/theme.tres" % places[dream_index]) as DreamTheme


## 分步產生地圖，期間畫面顯示「入夢中」。
func build(map_seed: int) -> void:
	_build_token += 1
	var token := _build_token
	theme = theme_now()
	is_arena = false
	has_failed = false
	is_building = true
	world.process_mode = Node.PROCESS_MODE_DISABLED
	var layout := DreamLayout.new()
	layout.begin(theme, map_seed)
	while not layout.step(BUILD_BUDGET_MS):
		await get_tree().process_frame
		if token != _build_token:
			return
	if layout.error != "":
		_failures += 1
		if _failures < 4:
			build(map_seed + 1)
		else:
			_failures = 0
			has_failed = true
			if story != null:
				story.give_up()
		return
	_failures = 0
	_apply(layout, map_seed)


## 直接進王的場地。
func build_arena(map_seed: int) -> void:
	# 先確認有場地，才能打斷正在產生的地圖，不然會永遠停在「入夢中」。
	if theme_now().arena == null:
		if not is_building:
			_pop(player, "這個夢還沒有王", Color(0.8, 0.78, 0.9), 12)
		return
	_build_token += 1
	theme = theme_now()
	var layout := DreamLayout.new()
	layout.build_arena(theme, theme.arena, map_seed)
	_apply(layout, map_seed)
	is_arena = true
	boss = _swap_guard_for_boss()


## 一次算完，給自動檢查用。
func build_now(map_seed: int) -> void:
	_build_token += 1
	theme = theme_now()
	var layout := DreamLayout.new()
	layout.begin(theme, map_seed)
	layout.finish()
	_apply(layout, map_seed)


func _apply(layout: DreamLayout, map_seed: int) -> void:
	if layout.error != "":
		push_error("夢境地圖產生失敗：%s" % layout.error)
		return
	is_building = false
	is_arena = false
	boss = null
	loop = null
	_map_seed = map_seed
	Feel.reset()
	for child: Node in world.get_children():
		if child != player:
			world.remove_child(child)
			child.queue_free()
	markers.clear()
	_hit_labels.clear()
	_loot.clear()
	shards = 0
	_picked = 0
	gear_found = 0
	kills = 0
	elapsed = 0.0
	_next_refusal = 0.0
	finished = false
	_down_time = 0.0
	_repath_left = 0.0
	player.forgotten = null
	player.is_lit = false
	_forget_left = theme.forget_every
	player.glow = 1.0
	_gloom = theme.gloom
	TdRule.begin(self, lights.figure_material(_look, false))
	if story != null and job.is_main:
		world.add_child(TdFarLight.create(self, DreamScenery.glow_material()))
	RenderingServer.set_default_clear_color(theme.sky)
	var has_art := theme.atlas != null
	if story != null and not job.is_main:
		# 散客借用這張地圖時，不會有別人的東西。
		layout.relic_cell = Vector2i(-1, -1)
	map.apply(layout, theme, lights.ground_material if has_art else null)
	show_air(has_art and lights.is_enabled)
	effects.clear()
	player.revive_at(TdMap.cell_center(map.start_cell))
	world.process_mode = Node.PROCESS_MODE_INHERIT

	if has_art:
		DreamScenery.new().build(layout, theme, lights, world, player)
	else:
		for y: int in map.size.y:
			for x: int in map.size.x:
				_add_prop(Vector2i(x, y))
	player.dress(_look, lights.figure_material(_look, has_art))
	_packs = TdPacks.new(self, layout.pack_cells, map_seed)
	_packs.spawn()
	# 王的場地沒有這條規則。
	if theme.loops and not layout.benches.is_empty():
		loop = TdLoop.create(self, layout.benches)
		world.add_child(loop)
	for cell: Vector2i in layout.shard_cells:
		add_shard(TdMap.cell_center(cell))
	guard = spawn_enemy(TdMap.cell_center(layout.guard_cell), TdEnemy.Kind.GUARD)
	# 同一張地圖每次都一樣，用順序就認得是哪一隻。
	for index: int in enemies().size():
		enemies()[index].set_meta(&"drop", "m%d" % index)
	guard.set_meta(&"drop", "guard")
	exit_marker = _add_marker(TdMap.cell_center(map.exit_cell), true)
	finds.scatter(layout, map_seed)
	_camera_at = player.position
	camera.position = player.position
	_update_lights(0.0)
	hud.minimap.map = map
	hud.minimap.queue_redraw()


## 「終點就是起點」：人回到起點，同一群又站在原地，守門的不再來。
## 上一圈打倒過的不會再掉東西，還沒打倒的照樣會掉。
func _go_round() -> void:
	var left: Array[String] = []
	for enemy: TdEnemy in enemies():
		if enemy.is_alive():
			left.append(enemy.get_meta(&"drop", ""))
		world.remove_child(enemy)
		enemy.queue_free()
	_hit_labels.clear()
	guard = null
	exit_marker.is_open = false
	player.place(TdMap.cell_center(map.start_cell))
	player.tape.clear()
	finds.go_round()
	_packs.spawn()
	for index: int in enemies().size():
		if "m%d" % index in left:
			enemies()[index].set_meta(&"drop", "m%d" % index)
	map.update_distance(player.ground)
	_camera_at = player.position
	camera.position = player.position
	finished = false
	world.process_mode = Node.PROCESS_MODE_INHERIT


## 找到沒剪過的那張票，門才真的開。
func found_ticket() -> void:
	exit_marker.is_open = true
	lights.flash(loop.bench, TdLoop.SHINE, 260.0, 3.0, 0.5)
	_pop(player, "這張票沒有剪過", TdLoop.PAPER, 14)
	if story != null:
		story.bark(&"ticket")


## 霧和最後的光暈。灰模用不到。
func show_air(value: bool) -> void:
	fog.visible = value
	post.visible = value


func goal_text() -> String:
	if finished or _is_deciding():
		return ""
	if loop != null and loop.goal() != "":
		return loop.goal()
	if exit_marker != null and exit_marker.is_open:
		return "門開了，走進去離開" if story == null or is_arena else "門開了，裡面有東西在等"
	if boss != null:
		return "打倒「%s」" % theme.boss.title
	if map.is_seen(map.exit_cell):
		return "打倒守門的東西"
	return "找到離開夢的門" if story == null else "找到這個夢最深處的門"


## 委託詞綴「門不見了」還剩幾秒，沒有這條就是無限。地圖和王一起算。
func time_left() -> float:
	var limit := job.total(&"limit")
	if limit <= 0.0:
		return INF
	return limit - elapsed - (story.spent if story != null else 0.0)


func enemies() -> Array[TdEnemy]:
	var found: Array[TdEnemy] = []
	for child: Node in world.get_children():
		var enemy := child as TdEnemy
		if enemy != null:
			found.append(enemy)
	return found


func _unhandled_input(event: InputEvent) -> void:
	if (story != null or director != null) and _is_test_key(event):
		return
	if event.is_action_pressed("reset_room") and not event.is_echo():
		if is_arena:
			build_arena(randi())
		else:
			build(randi())
	elif event.is_action_pressed("go_arena") and not event.is_echo():
		build_arena(randi())
	elif _pick_dream(event):
		build(randi())
	elif event.is_action_pressed("toggle_shake"):
		Feel.shake_enabled = not Feel.shake_enabled
	elif event.is_action_pressed("toggle_hitstop"):
		Feel.hitstop_enabled = not Feel.hitstop_enabled
	elif event.is_action_pressed("toggle_flash"):
		Feel.flash_enabled = not Feel.flash_enabled
		_pop(player, "閃光：%s" % ("正常" if Feel.flash_enabled else "減弱"), Color.WHITE, 12)
	elif event.is_action_pressed("toggle_light"):
		lights.set_enabled(not lights.is_enabled)
		show_air(theme.atlas != null and lights.is_enabled)


## 換地圖、直接打王、換夢，只有測試時能用。
func _is_test_key(event: InputEvent) -> bool:
	var key := event as InputEventKey
	var is_number := key != null and key.physical_keycode >= KEY_1 and key.physical_keycode <= KEY_9
	return is_number or event.is_action("reset_room") or event.is_action("go_arena")


## 數字鍵切換要測試的夢。
func _pick_dream(event: InputEvent) -> bool:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return false
	var index := int(key.physical_keycode) - int(KEY_1)
	if index < 0 or index >= places.size():
		return false
	dream_index = index
	return true


func _physics_process(delta: float) -> void:
	advance(delta)
	if finished or is_building:
		return
	if player.state == TdPlayer.State.DODGE and Engine.get_physics_frames() % 2 == 0:
		effects.ghost(player, lights.figure_material(_look, false))


func advance(delta: float) -> void:
	if finished or is_building:
		return
	elapsed += delta
	player.harm = job.harm() * (Commission.RULES.late_harm if time_left() <= 0.0 else 1.0)
	_repath_left -= delta
	if _repath_left <= 0.0 and not _is_deciding():
		_repath_left = REPATH_TIME
		map.update_distance(player.ground)
		map.reveal(player.ground)
		hud.minimap.queue_redraw()
	if not player.is_alive():
		if director != null or _use_ticket():
			return
		_down_time += delta
		if _down_time >= 1.5 and story != null:
			story.wake()
		elif _down_time >= 1.5:
			if is_arena:
				build_arena(_map_seed)
			else:
				build(_map_seed)
		return
	if _is_deciding():
		return
	if is_arena and exit_marker.is_open:
		# 王的事結束了，夢的規則也停。
		player.forgotten = null
	else:
		_tick_forget(delta)
		if theme.dims_in > 0.0:
			_tick_dim(delta)
	for marker: TdMarker in markers.duplicate():
		if marker.ground.distance_to(player.ground) > 22.0:
			continue
		if marker.is_exit:
			if marker.is_open:
				_leave()
		else:
			_take_shard(marker)
			if job.total(&"restless") <= 0.0:
				player.heal(6.0)
			markers.erase(marker)
			marker.queue_free()
	for loot: TdLoot in _loot.duplicate():
		if loot.ground.distance_to(player.ground) <= 24.0:
			_take_loot(loot)


## 傳奇「沒剪過的車票」：每張委託第一次驚醒時，回到幾秒前站的地方。
func _use_ticket() -> bool:
	var back := player.talents.total(&"turn_back")
	var then := player.tape.ago(back)
	if back <= 0.0 or job.is_punched or then == null:
		return false
	job.is_punched = true
	player.revive_at(player.tape.free_spot(back, map, player.ground))
	# 至少留四成體力，才不會一醒來又倒。
	player.health = maxf(then.health, player.max_health * Damage.COME_BACK)
	player.protect(Damage.COME_BACK_TIME)
	effects.pawn.tear(player.ground, 3)
	_pop(player, "車票剪掉了", TdLoop.PAPER, 15)
	return true


## 夢的規則「忘掉一招」。正在放的那招放得完，輪流忘，不會一直是同一招。
func _tick_forget(delta: float) -> void:
	if theme.forget_every <= 0.0:
		return
	_forget_left -= delta
	if _forget_left > 0.0:
		return
	if player.forgotten != null:
		_pop(player, "想起來了", Color(1.0, 0.92, 0.66), 12)
		player.forgotten = null
		_forget_left = theme.forget_every - theme.forget_time
		return
	var next := _forget_turn % player.skills.size()
	_forget_turn += 1
	player.forgotten = player.skills[next]
	_forget_left = theme.forget_time
	_pop(player, "忘了怎麼「%s」" % player.forgotten.data.title, Color(1.0, 0.86, 0.5), 13)


## 夢的規則「越來越暗」。用提燈揮打打中敵人才會亮回來，在 TdPlayer._strike()。
func _tick_dim(delta: float) -> void:
	var before := player.glow
	player.glow = maxf(player.glow - delta / theme.dims_in, 0.0)
	if before > 0.3 and player.glow <= 0.3:
		_pop(player, "燈快熄了", Color(1.0, 0.86, 0.5), 13)


func _take_shard(marker: TdMarker) -> void:
	# 多給的攤在每次撿的時候，加五成就是每兩次多一個。
	var more := job.total(&"shards")
	var bonus := floori((_picked + 1) * more + 0.001) - floori(_picked * more + 0.001)
	_picked += 1
	for index: int in 1 + bonus:
		shards += 1
		if story == null:
			continue
		var own := Commission.shard_of(job.client_id)
		var kind := Gear.shard_kind(job.map_seed, story.found + shards - 1, own)
		var words: String = Gear.SHARD_NAMES[kind] + "碎屑"
		# 驚醒後重打同一張單，撿過的不會再給。
		if story.found + shards <= job.taken:
			words = "撿過了"
		var label := _pop(player, words, Gear.SHARD_TINTS[kind], 11)
		label.position = marker.position + Vector2(0, -24 - index * 13)


func _take_loot(loot: TdLoot) -> void:
	# 傳奇滿了也收，不能因為木箱沒整理就丟掉。
	var is_full := story != null and Story.bag.size() + story.loot.size() >= Gear.RULES.bag_size
	if is_full and not loot.item.base.is_legend:
		_on_skill_refused("木箱滿了")
		return
	if story != null:
		story.loot[loot.id] = loot.item
	gear_found += 1
	var label := _pop(player, loot.item.base.title, loot.item.tint(), 13)
	label.position = loot.position + Vector2(0, -28)
	_loot.erase(loot)
	loot.queue_free()


## 打倒時掉裝備。照地圖和順序決定，重打同一張單不會再洗一次。
func _drop_loot(enemy: TdEnemy, spot := enemy.ground) -> void:
	if not enemy.has_meta(&"drop"):
		return
	var from: String = enemy.get_meta(&"drop")
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([job.map_seed, from])
	var found := Gear.drops(
		rng, job.tier, enemy == guard and boss == null, enemy == boss, job.total(&"loot")
	)
	var is_struck := enemy == boss and job.verdict == Commission.Verdict.STRUCK
	if is_struck and Commission.legend_of(job.client_id) != &"":
		# 打倒的，他忘了那是誰的，就掉在這裡。
		found.append(GearItem.create(Gear.find_legend(Commission.legend_of(job.client_id), false)))
	lay_loot(found, from, spot)


## 把裝備攤在地上。from 是從哪裡掉的，同一張單撿過就不再給。
func lay_loot(found: Array[GearItem], from: String, spot: Vector2) -> void:
	for index: int in found.size():
		var id := "%s_%d" % [from, index]
		if story != null and (id in job.looted or story.loot.has(id)):
			continue
		var at := spot + Vector2(index * 26.0 - (found.size() - 1) * 13.0, 0)
		if not map.fits(at, 8.0):
			at = spot
		var loot := TdLoot.create(found[index], id, at)
		loot.position = TdMap.to_screen(at).round() + Vector2(0, map.drop_at(at))
		world.add_child(loot)
		_loot.append(loot)


func _is_deciding() -> bool:
	return story != null and story.is_deciding()


## 王停下來了：場上會傷人的東西、夢的規則全部收掉，誰都不會再受傷。
func quiet() -> void:
	player.protect(0.2)
	Feel.freeze(0.2)
	_drop_casts()
	get_tree().call_group(TdChaser.GROUP, &"queue_free")
	for child: Node in world.get_children():
		if child is TdLob or child is TdRecall or child is TdHazard:
			child.queue_free()


## 放下燈：王沒有倒，該掉的照掉，門也開。東西掉在牠原本站的地方，才不會被大衣擋住。
func let_go(at: Vector2) -> void:
	_drop_loot(boss, at)
	exit_marker.is_open = true


## 走進門：招式和特效全部收掉，畫面不能停在一半。
func _leave() -> void:
	finished = true
	world.process_mode = Node.PROCESS_MODE_DISABLED
	player.casting = null
	effects.clear()
	_drop_casts()
	for child: Node in world.get_children():
		if child is TdLob or child is TdRecall or child is TdHazard:
			child.queue_free()
	if loop != null and loop.turn_back():
		if story != null:
			await story.go_round()
		_go_round()
		return
	if story != null:
		story.pass_door()


## 收掉主角放出去、還沒生效完的東西。他倒下時也要收，不然人醒了王才被打倒。
func _drop_casts() -> void:
	for child: Node in world.get_children():
		if casts.any(func(kind: GDScript) -> bool: return is_instance_of(child, kind)):
			child.queue_free()


func _process(delta: float) -> void:
	_tick_screen(delta)
	var lead := (get_local_mouse_position() - player.position).limit_length(160.0) * 0.12
	if player.scripted:
		lead = Vector2.ZERO
	var target := player.position + Vector2(0, -16) + lead
	var is_near := is_instance_valid(boss) and boss.is_alive() and boss.state != TdEnemy.State.SLEEP
	if director != null:
		target = director.camera_spot()
	elif _is_deciding():
		target = story.verdict.camera_spot()
	elif is_near and not boss.has_stopped:
		# 王很高，鏡頭往牠那邊靠，頭才不會被切掉。
		var toward := boss.camera_spot() + Vector2(0, -50) - player.position
		target += toward.limit_length(240.0) * 0.32
	_camera_at = _camera_at.lerp(target, 1.0 - exp(-10.0 * delta))
	# 鏡頭停在整數像素，像素圖才不會抖動。
	camera.position = _camera_at.round()
	camera.offset = Feel.shake_offset()
	if not is_building:
		_update_lights(delta)


## 追擊時全場變暗，收刀後慢慢亮回來。
func _tick_screen(delta: float) -> void:
	var is_chasing := player.casting is SkillChase
	_veil = move_toward(_veil, 1.0 if is_chasing else 0.0, delta * (14.0 if is_chasing else 5.0))
	if not Feel.is_frozen():
		_jolt = move_toward(_jolt, 0.0, delta * 18.0)
	var finish := post.get_node("Finish") as ColorRect
	var grade := finish.material as ShaderMaterial
	grade.set_shader_parameter("veil", _veil * 0.85)
	grade.set_shader_parameter("jolt", _jolt)
	# 全場變暗時主角鑲一圈紫光，才不會找不到自己。
	player.set_effect_color(&"outline_light", CHASE_EDGE * _veil)


## 更新光影：提燈、出口、碎屑一定亮，附近的角色會擋光。
func _update_lights(delta: float) -> void:
	if theme == null or theme.atlas == null:
		return
	fog.position = camera.position
	var lantern := player.lantern_lamp()
	lantern.radius *= lerpf(0.5, 1.0, player.glow)
	# 王停下來說話時亮回來，才看得到他們的樣子。
	_gloom = move_toward(_gloom, 0.0 if _is_deciding() else theme.gloom, delta)
	lights.darken(lerpf(0.12, 1.0, player.glow), _gloom)
	if theme.dims_in > 0.0 or theme.gloom > 0.0:
		# 越暗輪廓越亮：看不遠可以，看不到誰在打你不行。
		for foe: TdActor in player.living_enemies():
			var edge := BOSS_EDGE if foe == boss else ENEMY_EDGE
			var bright := player.glow * (1.0 - _gloom)
			foe.set_effect_color(&"edge_light", edge * lerpf(DARK_EDGE, 1.0, bright))
	var carried: Array[DreamLamp] = [lantern]
	for marker: TdMarker in markers:
		if not marker.visible or marker.position.distance_to(camera.position) > 460.0:
			continue
		if marker.is_exit:
			var power := 3.0 if marker.is_open else 1.3
			var tint := Color(1.0, 0.66, 0.32) if marker.is_open else Color(0.35, 0.95, 0.85)
			var at := marker.ground + Vector2(2, 12)
			carried.append(DreamLamp.create(at, 30.0, 190.0, tint, power))
		elif carried.size() < 8:
			var at := marker.ground + Vector2(3, 3)
			carried.append(DreamLamp.create(at, 14.0, 74.0, Color(0.3, 0.6, 1.0), 1.5))
	carried.append_array(finds.lamps(camera.position))
	if boss != null:
		carried.append_array(boss.lamps())
	if loop != null and loop.is_waiting():
		carried.append(loop.light())
	DreamSprite.threats.clear()
	var bodies: Array[Vector4] = [Vector4(player.ground.x, player.ground.y, 6.0, 40.0)]
	for enemy: TdEnemy in enemies():
		if enemy.is_alive() and enemy.position.distance_to(camera.position) < 460.0:
			if enemy.state != TdEnemy.State.SLEEP and enemy.position.distance_to(player.position) < 200.0:
				DreamSprite.threats.append(enemy.position)
			bodies.append(Vector4(enemy.ground.x, enemy.ground.y, enemy.radius * 0.85, enemy.tall))
	lights.tick(delta, camera.position, carried, bodies)


func _add_prop(cell: Vector2i) -> void:
	var type := map.type_at(cell)
	if type == DreamLayout.VOID or type == DreamLayout.FLOOR:
		return
	var prop := TdProp.new()
	prop.setup(cell, type, theme, player)
	world.add_child(prop)


func spawn_enemy(at: Vector2, kind: TdEnemy.Kind) -> TdEnemy:
	var enemy := TdPacks.make(kind, theme.mob)
	enemy.map = map
	enemy.toughness = job.life()
	var sheet := TdPacks.sheet_of(kind, theme.mob)
	enemy.place(at)
	enemy.defeated.connect(_on_enemy_defeated.bind(enemy))
	world.add_child(enemy)
	enemy.dress(sheet, lights.figure_material(sheet, theme.atlas != null))
	enemy.figure.material.set_shader_parameter("edge_light", ENEMY_EDGE)
	_connect_enemy(enemy)
	return enemy


func _connect_enemy(enemy: TdEnemy) -> void:
	enemy.has_foresight = job.total(&"foresight") > 0.0
	enemy.panic_most = Damage.PANIC_MAX + int(player.talents.total(&"panic_more"))
	enemy.charm_more = player.talents.total(&"love_more")
	enemy.is_only_love = player.talents.total(&"love_one") > 0.0
	enemy.evaded.connect(func() -> void: _pop(enemy, "閃過", Color(0.8, 0.78, 0.95), 12))
	enemy.panic_hurt.connect(_on_panic_hurt.bind(enemy))
	enemy.charm_started.connect(_on_charm_started.bind(enemy))
	enemy.charm_ended.connect(_on_charm_ended.bind(enemy))
	enemy.struck_kin.connect(_on_struck_kin)
	enemy.landed.connect(effects.mobs.land)
	enemy.shielded.connect(func(friend: TdEnemy) -> void:
		effects.mobs.shield_up(enemy.ground, friend.ground))
	enemy.shield_broken.connect(func() -> void:
		effects.mobs.shield_break(enemy.ground, enemy.tall))
	enemy.charged.connect(func() -> void: effects.dust(enemy.ground, 14))


func _on_charm_ended(enemy: TdEnemy) -> void:
	effects.love.break_love(enemy.ground, enemy.tall)
	# 烙印「叫錯名字」。正在算這一格的敵人，等算完再炸。
	# 被別人的名字炸倒的不再炸，不然一次會清光整群。
	if (
		&"whisper" in player.branded and not enemy.is_guard
		and not TdBlast.is_calling and player.is_alive()
	):
		var blast := TdBlast.create(player, enemy, BURST)
		blast.is_name = true
		world.add_child.call_deferred(blast)


## 場地裡本來站守門人的地方，換成這個夢的王。
func _swap_guard_for_boss() -> TdBoss:
	var at := guard.ground
	world.remove_child(guard)
	guard.queue_free()
	var numbers: BossData = theme.boss if director == null else director.coat
	var king := numbers.make()
	king.map = map
	king.make_boss(numbers)
	king.toughness = job.life()
	king.place(at)
	king.furnish(self)
	king.set_meta(&"drop", "boss")
	king.defeated.connect(_on_enemy_defeated.bind(king))
	world.add_child(king)
	var sheet := theme.boss_sheet if theme.boss_sheet != null else STEPS
	if king is TdBossYesterday:
		# 你今天穿什麼，牠就穿什麼。
		sheet = _look
	king.dress(sheet, lights.figure_material(sheet, theme.atlas != null))
	king.figure.material.set_shader_parameter("edge_light", BOSS_EDGE)
	_connect_enemy(king)
	effects.steps.watch(king, lights.figure_material(sheet, false))
	king.enraged.connect(_on_boss_enraged)
	guard = king
	return king


func _on_boss_enraged() -> void:
	_kick(4.0, 8.0)
	_say(boss, boss.data.rage_line, Color(1.0, 0.5, 0.42))


## 頭上的一句話，比傷害數字高一截才不會疊在一起。
func _say(enemy: TdEnemy, text: String, color: Color) -> void:
	var label := _pop(enemy, text, color, 16)
	label.position = enemy.position + Vector2(0, -enemy.tall - 52.0)


func _add_marker(at: Vector2, as_exit: bool) -> TdMarker:
	var marker := TdMarker.new()
	marker.ground = at
	marker.is_exit = as_exit
	marker.position = TdMap.to_screen(at).round() + Vector2(0, map.drop_at(at))
	marker.atlas = theme.atlas
	marker.sheet_material = lights.sprite_material
	world.add_child(marker)
	markers.append(marker)
	return marker


func add_shard(at: Vector2) -> void:
	_add_marker(at, false)


func _on_enemy_defeated(enemy: TdEnemy) -> void:
	kills += 1
	enemy_fell.emit(enemy)
	_spread_panic(enemy)
	if enemy.hunter != null:
		enemy.hunter.pull(enemy.ground)
	_drop_loot(enemy)
	if player.is_alive():
		player.heal(player.talents.total(&"drain"))
	if enemy.fuse == null and randf() < minf(player.talents.total(&"blast"), Damage.BLAST_CAP):
		# 裝備的機率爆開：炸倒的再擲一次機率，不像輔助那樣一定接著炸。
		var blast := TdBlast.create(player, enemy, BURST)
		world.add_child(blast)
	elif enemy.fuse != null:
		world.add_child(TdBlast.create(player, enemy))
	effects.vanish(enemy.ground, enemy.radius, enemy.tall)
	# 倒戈的已經站在我這邊，不重播。
	if (
		job.total(&"recall") > 0.0 and enemy != boss
		and not enemy.is_in_group(TdEnemy.CHARMED)
	):
		# 可能正在算這一下打到誰，等這一格算完再放。
		world.add_child.call_deferred(TdRecall.create(enemy, player))
	if enemy == guard:
		exit_marker.is_open = true
		if is_arena:
			# 贏了就結束，不會在撿東西的時候被追上。
			get_tree().call_group(TdChaser.GROUP, &"queue_free")


## 揮出去的瞬間放光弧，第三段砸地揚塵。
func _on_player_swung(step_index: int) -> void:
	var step := player.tuning.combo[step_index]
	effects.slash(player, step, player.half_angle(step_index), step_index)
	if step.staggers:
		effects.dust(player.ground + player.aim * step.reach * 0.7, 20)


func _on_skill_used(skill: Skill) -> void:
	if skill is SkillShadow:
		lights.flash(player.ground, Color(0.6, 0.35, 1.0), 130.0, 1.8, 0.25)
	elif skill is SkillBulb:
		effects.fear.beam(player.ground, player.aim)
	elif skill is SkillChase:
		_kick(2.0, 3.0)


func _on_skill_released(skill: Skill) -> void:
	if skill is SkillBulb:
		effects.fear.spit(player.ground, player.aim)
		_kick(3.0, 5.0)
	elif skill is SkillBus:
		effects.dust(player.ground + player.aim * 20.0, 8)
		_kick(2.0, 4.0)
	elif skill is SkillShadow:
		var data := skill.data
		effects.fear.open_shadow((skill as SkillShadow).spot, skill.reach(), data.duration)
		_kick(3.0, 5.0)


func _on_bell_rung(at: Vector2, reach: float, is_echo: bool) -> void:
	effects.pawn.ring(at, reach, is_echo)
	_kick(2.0, 3.0)


func _on_stamp_landed(at: Vector2, reach: float) -> void:
	effects.pawn.press(at, reach)
	_kick(3.0, 7.0)


func _on_alarm_shook(at: Vector2, reach: float, beat: int) -> void:
	effects.pawn.quake(at, reach, beat)
	_kick(2.0, 3.0 + 1.5 * beat)


func _on_whisper_begun() -> void:
	effects.love.whisper_open(player.ground, player.aim)
	_kick(2.0, 3.0)


func _on_charm_started(enemy: TdEnemy) -> void:
	effects.love.fall_in_love(enemy)
	_say(enemy, "恍神" if enemy.is_guard else "倒戈", Color(1.0, 0.72, 0.88))
	_kick(2.5, 4.0)


func _on_struck_kin(target: TdEnemy, hit: HitInfo, push: Vector2) -> void:
	effects.love.betray(target.ground, push)
	_show_damage(target, hit, Color(1.0, 0.6, 0.8))
	Feel.shake(1.5)


func _on_chase_finished(spots: Array[Vector2]) -> void:
	effects.fear.finish_chase(spots)
	_kick(4.0, 7.0)


## 大招的瞬間：畫面錯色加震動。關掉震動時兩個都沒有。
func _kick(color_split: float, shake: float) -> void:
	Feel.shake(shake)
	if Feel.shake_enabled and Feel.flash_enabled:
		_jolt = maxf(_jolt, color_split)


func _on_skill_refused(reason: String) -> void:
	# 連按時不要疊一堆字。
	if elapsed < _next_refusal:
		return
	_next_refusal = elapsed + 0.6
	_pop(player, reason, Color(0.8, 0.78, 0.9), 12)


## 每閃一次就在原地留下殘影。
func _on_player_hopped(from: Vector2, to: Vector2, target: Vector2) -> void:
	effects.ghost(player, lights.figure_material(_look, false), Color(0.75, 0.4, 1.0, 1.6))
	effects.fear.hop(from, to, target)


## 沾到黑影的敵人倒下時，把身上的恐慌傳給附近的敵人。
func _spread_panic(from: TdEnemy) -> void:
	if not from.is_stained() or from.panic_count() == 0:
		return
	var layers := from.panic_layers()
	effects.fear.erupt(from.ground)
	var threads := 0
	for enemy: TdEnemy in enemies():
		if enemy == from or not enemy.is_alive():
			continue
		if enemy.ground.distance_to(from.ground) > SPREAD_REACH:
			continue
		if map.has_sight(from.ground, enemy.ground):
			enemy.catch_panic(layers, player.talents.total(&"fear_time"))
			# 線太多會變成一團，一次最多畫幾條。
			if threads < MAX_THREADS:
				threads += 1
				effects.fear.thread(from.ground, enemy.ground)


## 讓黏在這個人身上的當票飄掉。
func drop_tickets(from: TdActor) -> void:
	for node: Node in world.get_children():
		if node is TdTicket and (node as TdTicket).target == from:
			(node as TdTicket)._drop()


func _on_panic_hurt(amount: float, enemy: TdEnemy) -> void:
	_pop(enemy, "%d" % maxi(roundi(amount), 1), Color(0.78, 0.55, 1.0), 10)
	effects.ink(enemy.ground, 6.0, 2)


func _on_attack_landed(target: TdActor, hit: HitInfo, push: Vector2) -> void:
	effects.hit(target.ground, push, hit.is_crit)
	_show_damage(target, hit, Color.WHITE)


func _show_damage(target: TdActor, hit: HitInfo, color: Color) -> void:
	if hit.blocked > 0.0 and hit.amount < 0.5:
		_pop(target, "擋住", Color(0.72, 0.72, 1.0), 12)
		return
	var id := target.get_instance_id()
	var label: FloatingText = null
	if is_instance_valid(_hit_labels.get(id)):
		label = _hit_labels[id]
	# 一把燈泡同時打中時合成一個數字，才看得清楚。
	if label == null or label.age > MERGE_TIME:
		label = _pop(target, "", color, 12)
		_hit_labels[id] = label
	label.age = 0.0
	label.total += hit.amount
	label.has_crit = label.has_crit or hit.is_crit
	if label.has_crit:
		label.color = Color(1.0, 0.8, 0.35)
	# 越痛字越大。
	label.font_size = clampi(roundi(9.0 + label.total * 0.18), 12, 22) + (3 if label.has_crit else 0)
	var mark := "！" if label.has_crit else ""
	label.text = "%d%s" % [roundi(label.total), mark]


func _on_player_damaged(hit: HitInfo) -> void:
	_pop(player, "-%d" % roundi(hit.amount), Color(1.0, 0.45, 0.45), 12)
	lights.flash(player.ground, Color(1.0, 0.25, 0.25), 90.0, 1.8, 0.15)


func _pop(target: TdActor, text: String, color: Color, font_size: int) -> FloatingText:
	var label := FloatingText.new()
	label.text = text
	label.color = color
	label.font_size = font_size
	label.z_index = 5
	label.position = target.position + Vector2(randf_range(-8, 8), -50.0)
	add_child(label)
	return label
