class_name FindCheck
extends RefCounted
## 隨機事件：放的位置、保險箱、凍住的夢、沒有人的櫃台、單局強化。由 topdown_runner 帶著跑。

const RunnerScript := preload("res://tests/topdown_runner.gd")
const STEP := 1.0 / 60.0

var run: RunnerScript
var room: TdRoom
var hero: TdPlayer


func _init(host: RunnerScript) -> void:
	run = host
	room = host._room
	hero = host._player


func all() -> void:
	_check_spots()
	_check_when()
	_check_same()
	_check_safe()
	_check_loop()
	_check_ice()
	_check_too_late()
	_check_counter()
	_check_reading()
	_check_boons()
	_check_words()
	_check_meet()
	await _check_engine()
	room.finds.forget()
	room.dream_index = 0
	run._reset()


## 換到有這種東西的地圖，並把別的怪都拿掉。
func _enter(kind: GDScript, twist := -1) -> TdFind:
	for map_seed: int in range(1, 200):
		room.build_now(map_seed)
		for find: TdFind in room.finds.all:
			if not is_instance_of(find, kind):
				continue
			if twist >= 0 and (find as TdSafe).twist != twist:
				continue
			for enemy: TdEnemy in room.enemies():
				room.world.remove_child(enemy)
				enemy.queue_free()
			hero.place(find.spot_around(30.0, 40.0))
			return find
	return null


func _tick(find: TdFind, seconds: float) -> void:
	for index: int in ceili(seconds / STEP):
		find.advance(STEP)


func _fell(enemies: Array[TdEnemy]) -> void:
	for enemy: TdEnemy in enemies:
		var hit := HitInfo.new()
		hit.amount = 99999.0
		enemy.has_foresight = false
		enemy.shield = 0.0
		enemy.receive(hit, Vector2.RIGHT)


func _check_spots() -> void:
	var bad: Array[String] = []
	var total := 0
	for index: int in RunnerScript.DREAMS.size() - 1:
		room.dream_index = index
		for map_seed: int in range(1, 9):
			room.build_now(map_seed)
			var where := "%s %d" % [RunnerScript.DREAMS[index], map_seed]
			var finds := room.finds.all
			total += finds.size()
			if finds.size() < 2:
				bad.append("%s 只有 %d 個" % [where, finds.size()])
			room.map.update_distance(hero.ground)
			if room.map.distance_at(room.map.exit_cell) < 0:
				bad.append(where + " 門走不到")
			for find: TdFind in finds:
				var cell := TdMap.cell_of(find.ground)
				if room.map.distance_at(cell + Vector2i.RIGHT) < 0:
					bad.append(where + " 走不到")
				for other: TdFind in finds:
					if other != find and other.ground.distance_to(find.ground) < 8.0 * TdMap.TILE:
						bad.append(where + " 擠在一起")
	room.dream_index = 0
	run._check(
		"每張地圖都有兩三樣隨機事件，走得到、不擋路", bad.is_empty(),
		"平均 %.1f 個 %s" % [total / ((RunnerScript.DREAMS.size() - 1) * 8.0), "、".join(bad.slice(0, 5))]
	)


## 第一晚只教打和選，走回哥哥家的路上也沒有；其他的都有。
func _check_when() -> void:
	var job := Commission.new()
	job.is_main = true
	job.client_id = StoryLines.INES
	var is_right := not TdFinds.is_allowed(job, 1)
	job.client_id = &"paul"
	is_right = is_right and TdFinds.is_allowed(job, 2)
	job.client_id = TdHome.BROTHER
	is_right = is_right and not TdFinds.is_allowed(job, 10)
	job.client_id = &"paul"
	job.is_main = false
	is_right = is_right and TdFinds.is_allowed(job, 1)
	run._check("第一晚的主線和回家的路上沒有隨機事件", is_right)


func _check_same() -> void:
	var seen: Array[String] = []
	for index: int in 2:
		room.build_now(7)
		var words := ""
		for find: TdFind in room.finds.all:
			words += "%s%s%s" % [find.look(), find.ground, find.title()]
		seen.append(words)
	run._check("同一張地圖的隨機事件每次都一樣", seen[0] == seen[1] and seen[0] != "", seen[0])


func _check_safe() -> void:
	var given: Array[int] = []
	var waves: Array[int] = []
	for twist: int in 4:
		var safe := _enter(TdSafe, twist) as TdSafe
		var shards := room.markers.size()
		safe.use()
		var came := 0
		for index: int in 60:
			_tick(safe, 0.2)
			var foes := room.enemies().filter(func(foe: TdEnemy) -> bool: return foe.is_alive())
			if not foes.is_empty():
				came += 1
				_fell(room.enemies())
			if safe.stage == TdSafe.Stage.OPEN:
				break
		waves.append(came)
		given.append(room._loot.size())
		given.append(room.markers.size() - shards)
	run._check(
		"保險箱：打完幾波才開，四種脾氣給的不一樣",
		waves == [2, 3, 2, 2] and given == [2, 4, 3, 4, 2, 4, 2, 8], "%s %s" % [waves, given]
	)
	var hot := _enter(TdSafe, TdSafe.Twist.HOT) as TdSafe
	hot.use()
	_tick(hot, 4.0)
	var rings := room.world.get_children().filter(
		func(child: Node) -> bool: return child is TdHazard
	)
	run._check("會燙手的保險箱：打的時候腳下冒圈", not rings.is_empty())
	run._check("還沒打完不會開", hot.stage != TdSafe.Stage.OPEN and room._loot.is_empty())


## 「終點就是起點」會把怪收走，不能變成白拿。
func _check_loop() -> void:
	var safe := _enter(TdSafe, TdSafe.Twist.PLAIN) as TdSafe
	safe.use()
	_tick(safe, 1.5)
	var was_fighting := safe.stage == TdSafe.Stage.FIGHT
	room._go_round()
	var is_right := was_fighting and safe.is_waiting()
	# 影子還沒站起來就走進門，也一樣。
	var before := room.enemies().size()
	safe.use()
	_tick(safe, 0.3)
	safe.lock_again()
	_tick(safe, 3.0)
	is_right = is_right and safe.is_waiting() and room.enemies().size() == before
	run._check("沒打完怪就被收走，保險箱重新鎖上", is_right and room._loot.is_empty())
	safe.use()
	_tick(safe, 1.5)
	room.dream_index = RunnerScript.DREAMS.find("doors")
	_enter(TdSafe)
	var parcel := room.finds.wake(hero.ground + Vector2(20, 0), TdEnemy.Kind.LOCAL) as MobParcel
	parcel.ground += Vector2(MobParcel.LEASH * 2.0, 0)
	parcel._think(STEP, hero)
	var is_awake := parcel.state != TdEnemy.State.SLEEP
	# 路上本來就有的還是會。
	var other := room.spawn_enemy(parcel.ground, TdEnemy.Kind.LOCAL)
	other._enter(TdEnemy.State.APPROACH)
	other._think(STEP, hero)
	is_awake = is_awake and other.state == TdEnemy.State.SLEEP
	room.dream_index = 0
	run._check("保險箱引來的包裹離得再遠也不會裝成箱子", is_awake)


func _check_ice() -> void:
	var ice := _enter(TdTrapped) as TdTrapped
	var before := room.enemies().size()
	ice.use()
	_tick(ice, 1.0)
	var normal := room.spawn_enemy(ice.ground, ice._kind())
	run._check(
		"凍住的夢：放出來的比平常強很多",
		before == 0 and ice.elite.max_health > normal.max_health * 3.0
		and is_equal_approx(ice.elite.health, ice.elite.max_health)
		and ice.elite.damage > normal.damage * 1.2,
		"體力 %.0f 對 %.0f" % [ice.elite.max_health, normal.max_health]
	)
	var is_early := not room.finds.boons.is_empty()
	_fell([ice.elite])
	run._check(
		"打倒凍住的夢，這一場得到那份強化",
		not is_early and room.finds.boons == [ice.boon] and _has(ice.boon)
	)


## 主角先倒下，恐慌再把強敵燒死：不給強化，也不能把倒下的人補回血，不然永遠醒不來。
func _check_too_late() -> void:
	var is_right := true
	for boon: RunBoon in TdFinds.RULES.frozen:
		var ice := _enter(TdTrapped) as TdTrapped
		ice.boon = boon
		ice.use()
		_tick(ice, 1.0)
		hero.health = 0.0
		hero.state = TdPlayer.State.DOWN
		_fell([ice.elite])
		is_right = is_right and not hero.is_alive() and room.finds.boons.is_empty()
		hero.revive_at(hero.ground)
	run._check("先倒下才打倒凍住的夢：不給強化，照樣會驚醒", is_right)


## 站在櫃台前讀字，夢的規則和追著走的人都等著；走開才繼續。
func _check_reading() -> void:
	var bad: Array[String] = []
	for dream: String in ["hospital", "office", "flower", "lotto", "poles", "road"]:
		room.dream_index = RunnerScript.DREAMS.find(dream)
		var counter := _enter(TdCounter)
		hero.place(counter.ground + Vector2(24, 24))
		var rules := room.world.get_children().filter(func(child: Node) -> bool:
			return child is TdRule or child is TdChaser or child is TdSensor)
		if rules.is_empty() or not room.finds.is_reading():
			bad.append(dream + " 沒有規則")
		for rule: Node in rules:
			var clock := "_left" if rule is TdSensor else "_clock"
			var before: float = rule.get(clock)
			rule._physics_process(STEP)
			hero.place(counter.ground + Vector2(200, 0))
			rule._physics_process(STEP)
			hero.place(counter.ground + Vector2(240, 0))
			rule._physics_process(STEP)
			var after: float = rule.get(clock)
			hero.place(counter.ground + Vector2(24, 24))
			rule._physics_process(STEP)
			if after == before or rule.get(clock) != after:
				bad.append(dream)
	room.dream_index = 0
	run._check("在櫃台前讀字時，夢的規則會等", bad.is_empty(), "、".join(bad))


## 這份強化的每個數值都加在主角身上了。
func _has(boon: RunBoon) -> bool:
	var plain := room.finds._plain
	for stat: StringName in boon.stats:
		var gap := hero.talents.total(stat) - plain.total(stat)
		if not is_equal_approx(gap, boon.stats[stat]):
			return false
	return true


func _check_counter() -> void:
	var counter := _enter(TdCounter) as TdCounter
	var sides: Array[int] = []
	for way: Vector2 in [Vector2(-1, 1), Vector2(1, -1)]:
		hero.place(counter.ground + way.normalized() * 34.0)
		sides.append(counter.side())
	run._check("櫃台：站哪一邊就是選哪一樣", sides == [0, 1], str(sides))
	var foe := room.spawn_enemy(counter.ground + Vector2(90, 0), TdEnemy.Kind.SHADE)
	var was_calm := counter.refusal() == ""
	foe._enter(TdEnemy.State.APPROACH)
	run._check("有東西追著你時，櫃台不做生意", was_calm and counter.refusal() != "")
	_fell([foe])
	var deal := counter.offers[1]
	counter.use()
	run._check(
		"拿一樣就收攤，另一樣拿不到",
		room.finds.boons == [deal] and not counter.is_waiting() and room.finds.near() == null
	)


func _check_boons() -> void:
	room.build_now(3)
	var rules := TdFinds.RULES
	var full := hero.max_health
	var plain := hero.talents
	hero.health = full
	room.finds.gain(_boon(rules.frozen, &"wake"))
	var more := hero.max_health
	room.finds.gain(_boon(rules.deals, &"nerve"))
	run._check(
		"強化可以疊，睡意上限跟著變，當掉睡意不會驚醒",
		is_equal_approx(more, full + 30.0) and is_equal_approx(hero.max_health, full + 10.0)
		and hero.is_alive() and hero.health <= hero.max_health,
		"%.0f %.0f %.0f" % [full, more, hero.max_health]
	)
	var gem: SupportData = rules.lent[0]
	var skill := hero.skills[0]
	var held := hero.links_of(skill.data.id).all.size()
	var price: Dictionary[StringName, float] = {&"sleep": -15.0}
	room.finds.gain(RunBoon.lend(gem, skill.data, price))
	run._check("借來的輔助真的接在那一招上", gem in skill.links().all)
	room.build_arena(5)
	run._check("強化帶得進王的場地，場地裡沒有隨機事件",
		room.finds.boons.size() == 3 and room.finds.all.is_empty()
		and gem in skill.links().all)
	room.build_now(4)
	run._check(
		"換一場就全部歸零",
		room.finds.boons.is_empty() and hero.talents == plain
		and is_equal_approx(hero.max_health, full)
		and hero.links_of(skill.data.id).all.size() == held
	)


func _boon(from: Array[RunBoon], id: StringName) -> RunBoon:
	return from.filter(func(boon: RunBoon) -> bool: return boon.id == id)[0]


## 卡片和暫停畫面寫得下，代價一定看得到。
func _check_words() -> void:
	var bad: Array[String] = []
	var rules := TdFinds.RULES
	for boon: RunBoon in rules.frozen + rules.deals:
		if (boon in rules.deals) == boon.pawned().is_empty() or boon.gains().is_empty():
			bad.append(boon.title + " 代價不對")
		for line: String in boon.gains():
			if HudArt.width_of(line, 10) > FindHud.CARD.x - 20.0:
				bad.append(line)
		for line: String in boon.gains(true) + boon.pawned():
			if HudArt.width_of(line, 10) > 146.0:
				bad.append(line)
	for gem: SupportData in rules.lent:
		for skill: SkillData in Links.SKILLS:
			var line := "接在「%s」上：%s" % [skill.title, gem.brief]
			if HudArt.width_of(line, 10) > FindHud.CARD.x - 20.0:
				bad.append(line)
	run._check("強化的字都寫得下，交易一定寫出代價", bad.is_empty(), "、".join(bad))


## 每種地圖專屬的怪都有名字和提示。睡著的不會先說破，醒來只介紹一次。
func _check_meet() -> void:
	var bad: Array[String] = []
	for kind: StringName in TdPacks.LOCALS:
		var about: Array = TdPacks.LOCALS[kind]
		var words := about[1] as String
		if about[0] as String == "" or words == "" or HudArt.width_of(words) > 290.0:
			bad.append("%s「%s」" % [kind, words])
		if not ResourceLoader.exists("res://scripts/topdown/mob_%s.gd" % kind):
			bad.append(kind)
	_enter(TdSafe)
	var kept := Story.met
	Story.met = []
	var finds := room.finds
	finds.met_age = INF
	var foe := room.spawn_enemy(hero.ground + Vector2(60, 0), TdEnemy.Kind.LOCAL)
	finds._meet()
	var is_right := Story.met.is_empty()
	foe._enter(TdEnemy.State.APPROACH)
	finds._meet()
	is_right = is_right and Story.met == [room.theme.mob] and finds.met_age == 0.0
	finds.met_age = 9.0
	finds._meet()
	is_right = is_right and finds.met_age == 9.0
	Story.met = kept
	run._check("第一次遇到地圖專屬的怪會介紹，只介紹一次", is_right and bad.is_empty(), str(bad))


## 讓引擎自己跑，三樣都用一次，不能有錯也不能卡住。
func _check_engine() -> void:
	var opened := 0
	for kind: GDScript in [TdSafe, TdTrapped, TdCounter]:
		var find := _enter(kind)
		hero.protect(9.0)
		find.use()
		for index: int in 8:
			await run.get_tree().create_timer(0.4).timeout
			_fell(room.enemies())
		opened += int(not find.is_waiting())
	run._check("引擎自己跑：三樣都用得完", opened == 3)
