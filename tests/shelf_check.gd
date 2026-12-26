class_name ShelfCheck
extends RefCounted
## 庫房、打散、歸還，和技能怎麼拿到。由 story_runner 帶著跑，借它開鋪子和夢境。

const RunnerScript := preload("res://tests/story_runner.gd")
const PATH := "user://test_shelf.json"

var run: RunnerScript


func _init(host: RunnerScript) -> void:
	run = host


func all() -> void:
	_check_room()
	_check_leaving()
	_check_mains()
	_check_save()
	await _check_rack()
	await _check_torch()
	await _check_umbrella()
	await _check_places()
	await _check_silent()
	_check_old_things()
	_check_missed()
	_check_wild()
	await _check_legends()
	await _check_keys()
	_check_trigger_rules()
	await _check_trigger_rack()
	await _check_brand()


## 直接放一個收押的夢進來。
func _keep(gift: StringName, who: StringName = &"", night: int = 2) -> DreamRecord:
	var record := DreamRecord.new()
	record.client = "考生" if who == &"" else Commission.PLANS[who][0] as String
	record.client_id = who
	record.is_main = who != &""
	record.fate = DreamRecord.Fate.KEPT
	record.night = night
	record.gift = gift
	Story.records.append(record)
	return record


func _begin() -> void:
	Story.reset()
	Story.night = 2
	Story.visited_night = 2
	Story.phase = Story.Phase.FREE


func _check_room() -> void:
	_begin()
	var first := _keep(&"again")
	Links.toggle(first, &"bell")
	for index: int in 11:
		_keep(&"fear")
	var is_right := Shelf.store(first) == "" and first.linked == &""
	is_right = is_right and Links.on(&"bell").is_empty() and Story.kept().size() == 11
	is_right = is_right and Links.gems().size() == 11 and Shelf.lift(first) == ""
	is_right = is_right and Story.kept().size() == 12
	run._check("收進庫房就不生效，接著的輔助會拆下來，拿得回來", is_right)
	Story.refill_board()
	Story.accept(Story.board[0])
	var extra := Story.settle(DreamRecord.Fate.KEPT)
	is_right = extra.stored and Story.kept().size() == 12 and Shelf.stored() == [extra]
	is_right = is_right and Shelf.lift(extra) != "" and extra.stored and not Shelf.is_full()
	for index: int in Shelf.ROOM - 1:
		_keep(&"love").stored = true
	var view := ChoiceView.new()
	is_right = is_right and view.is_full(DreamRecord.Fate.KEPT) and Shelf.store(first) != ""
	is_right = is_right and not first.stored and not view.is_full(DreamRecord.Fate.RETURNED)
	view.free()
	run._check("架子滿了先進庫房，兩邊都滿才不能收押", is_right)


func _check_leaving() -> void:
	_begin()
	Story.accept(JobCheck.forge(3, [&"foresight"]))
	var record := Story.settle(DreamRecord.Fate.KEPT)
	# 第 3 階多三成，加上詞綴的兩成。
	var is_right := record.worth == 16 and Story.shards == 0 and Shelf.dust_of(record) == 32
	var other := _keep(&"love")
	other.worth = 16
	Shelf.give_back(record)
	is_right = is_right and Story.shards == 16 and record.fate == DreamRecord.Fate.RETURNED
	Shelf.scatter(other)
	is_right = is_right and Story.shards == 48 and other.fate == DreamRecord.Fate.SCATTERED
	is_right = is_right and Story.kept().is_empty() and Shelf.stored().is_empty()
	is_right = is_right and Story.records.size() == 2 and Story.depth == 3
	run._check("架上的夢能歸還，打散拿兩倍碎屑但永遠不見", is_right, "%d 個" % Story.shards)


func _check_mains() -> void:
	_begin()
	Story.night = 3
	var ines := _keep(&"", &"ines", 1)
	var paul := _keep(&"", &"paul", 2)
	var gem := _keep(&"again")
	Links.toggle(gem, &"teeth")
	var is_right := Links.has_skill(&"teeth") and Links.has_skill(&"chase") and gem.linked == &"teeth"
	Shelf.store(paul)
	is_right = is_right and not Links.has_skill(&"teeth") and gem.linked == &""
	is_right = is_right and Shelf.nights_left(ines) == 1 and Shelf.nights_left(paul) == -1
	run._check("主線的夢放在架上才會那一招，收走就拆掉", is_right)
	Story.night = 9
	Shelf.hand_over()
	is_right = "換成送的" in Shelf.gift_of(paul) and "不會換" in Shelf.gift_of(ines)
	Shelf.give_back(paul)
	Shelf.give_back(ines)
	is_right = is_right and Story.shards == 0 and Story.bag.size() == 1 and _legends() == 2
	is_right = is_right and Story.bag[0].base.id == &"milk_tooth_gift"
	is_right = is_right and Story.worn[2].base.id == &"night_shoes_found"
	run._check("烙印前歸還換成他送的，烙印後還是撿到的那件；有代價的先放木箱", is_right)


func _check_save() -> void:
	run._clear_saves(PATH)
	Story.save_path = PATH
	_begin()
	var record := _keep(&"love")
	record.worth = 27
	Shelf.store(record)
	Story.offer(Commission.main(&"paul"))
	Story.refill_board()
	Story.accept(Story.board[0])
	Story.reset()
	var is_right := Story.load_game() and Shelf.stored().size() == 1 and Story.kept().is_empty()
	is_right = is_right and Shelf.stored()[0].worth == 27 and Story.job.client_id == &""
	is_right = is_right and Story.offered != null and Story.offered.client_id == &"paul"
	Story.settle(DreamRecord.Fate.RETURNED)
	Story.reset()
	is_right = is_right and Story.load_game() and Story.shards >= 10 and Story.job == null
	is_right = is_right and Story.records.size() == 2
	# 這一版之前的存檔沒有這兩欄。
	var old := FileAccess.get_file_as_string(PATH).replace("\"stored\"", "\"a\"")
	run._put(PATH, old.replace("\"worth\"", "\"b\""))
	Story.reset()
	is_right = is_right and Story.load_game() and Story.kept().size() == 1
	is_right = is_right and Story.kept()[0].worth == Story.RETURN_SHARDS
	run._check("庫房和等著的客人都會存檔，舊存檔讀得進來", is_right)
	run._clear_saves(PATH)
	Story.save_path = ""


func _keys(codes: Array[Key]) -> void:
	for code: Key in codes:
		run._press(code)
		await run._frames(2)


## 真的按鍵：換頁、收進庫房、歸還、打散，後兩個要按兩次。
func _check_rack() -> void:
	_begin()
	Story.night = 3
	var gems: Array[DreamRecord] = [_keep(&"again"), _keep(&"fear"), _keep(&"love"), _keep(&"burst")]
	var paul := _keep(&"", &"paul")
	await run._open_shop()
	await run._until(func() -> bool: return not run._shop.is_busy)
	var rack := run._shop.rack
	run._shop.interact(&"shelf")
	await run._seconds(0.5)
	await _keys([KEY_S, KEY_F])
	var is_right := gems[0].stored and Story.kept().size() == 4 and not rack.is_acting
	await _keys([KEY_W, KEY_W])
	is_right = is_right and rack.page == 1 and rack.picked() == gems[0]
	await _keys([KEY_F, KEY_F])
	is_right = is_right and not gems[0].stored and rack.picked() == null and rack.visible
	# 空的那一頁按什麼都不會壞。
	await _keys([KEY_S, KEY_F, KEY_D, KEY_F])
	is_right = is_right and rack.page == 1 and Story.kept().size() == 5
	await _keys([KEY_W])
	run._check("架子按鍵就能換頁、收進庫房、拿回來", is_right and rack.page == 0)
	await _keys([KEY_S, KEY_D, KEY_F])
	is_right = gems[0].fate == DreamRecord.Fate.KEPT
	# 換到別的再換回來，要重新按兩次。
	await _keys([KEY_D, KEY_A, KEY_F])
	is_right = is_right and gems[0].fate == DreamRecord.Fate.KEPT
	await _keys([KEY_ESCAPE])
	is_right = is_right and rack.visible and not rack.is_acting and Story.shards == 0
	await _keys([KEY_S, KEY_D, KEY_F, KEY_F])
	is_right = is_right and run._shop.pouch.visible and not rack.is_grid
	run._check("歸還要按兩次，離開或換選項就重算", is_right)
	await run._seconds(0.5)
	await run._shot("27_pouch")
	await _keys([KEY_ESCAPE])
	is_right = gems[0].fate == DreamRecord.Fate.KEPT and Story.shards == 0
	await _keys([KEY_F])
	if not run._shop.pouch.visible:
		await _keys([KEY_F])
	await run._seconds(0.5)
	await _keys([KEY_D, KEY_D, KEY_F])
	is_right = is_right and gems[0].fate == DreamRecord.Fate.RETURNED and Story.shards == 10
	is_right = is_right and Story.bits.get(Gear.SHARDS[2], 0) == 10 and rack.visible
	run._check("歸還散客的夢，碎屑全是自己選的那一種，也能先不要", is_right, str(Story.bits))
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = rack._cell_box(Story.kept().find(paul)).get_center()
	rack.handle(click)
	click.position = rack._act_box(LinkView.SCATTER).get_center()
	rack.handle(click)
	is_right = paul.fate == DreamRecord.Fate.KEPT and "Paul的夢會永遠不見" in rack.words()
	is_right = is_right and "燈泡散射" in rack.words()
	await run._seconds(0.2)
	await run._shot("26_scatter")
	# 連點兩下不算按兩次。
	click.double_click = true
	rack.handle(click)
	is_right = is_right and paul.fate == DreamRecord.Fate.KEPT
	click.double_click = false
	rack.handle(click)
	is_right = is_right and paul.fate == DreamRecord.Fate.SCATTERED and Story.shards == 30
	click.position = rack._tab_box(1).get_center()
	rack.handle(click)
	is_right = is_right and rack.page == 1
	run._check("主線的夢打散前看得到名字和後果，滑鼠也要點兩次", is_right)
	await _keys([KEY_ESCAPE])
	_check_mouse(rack, click)


## 從夢往下移到「打散」，路過的格子不能把選擇搶走；正在接輔助也按得到。
func _check_mouse(rack: LinkView, click: InputEventMouseButton) -> void:
	_begin()
	for index: int in 9:
		_keep(&"fear")
	rack.turn_to(0)
	rack.clock = 1.0
	var aim := Story.kept()[1]
	var from := rack._cell_box(1).get_center()
	var to := rack._act_box(LinkView.SCATTER).get_center()
	click.position = from
	rack.handle(click)
	var is_right := rack.is_placing and rack.picked() == aim
	for step: int in 41:
		var motion := InputEventMouseMotion.new()
		motion.position = from.lerp(to, step / 40.0)
		rack.handle(motion)
	click.position = to
	rack.handle(click)
	rack.handle(click)
	is_right = is_right and aim.fate == DreamRecord.Fate.SCATTERED and Story.kept().size() == 8
	run._check("滑鼠滑過別的夢，不會處置錯", is_right)
	rack.turn_to(0)
	rack.steer(Vector2.RIGHT * 4.0)
	rack.steer(Vector2.DOWN)
	is_right = rack.index == 7 and not rack.is_acting
	rack.steer(Vector2.DOWN)
	run._check("第二排沒放滿，往下也停得到", is_right and rack.is_acting)


## 不太亮的手電筒：恐慌疊到 20 層，直接傷害剩八成，恐慌本身不變弱。
func _check_torch() -> void:
	_begin()
	var found: Array[float] = []
	for is_worn: bool in [false, true]:
		if is_worn:
			Story.worn[3] = GearItem.create(Gear.find_base(&"milk_tooth"))
		Story.accept(Commission.main(&"paul"))
		await run._open_dream()
		var player := run._room.player
		player.talents.learn(player.talents.taken)
		player.talents = Story.talents.with(Gear.totals())
		var foe := run._room.enemies()[0]
		foe.max_health = 99999.0
		foe.health = foe.max_health
		var hit := HitInfo.new()
		hit.amount = 100.0
		hit.panic = 25
		player.talents.add_to(hit, false, 20.0, 1.0)
		foe.receive(hit, Vector2.RIGHT)
		found.append(foe.max_health - foe.health)
		found.append(float(foe.panic_count()))
		found.append(foe.panic_layers()[0].x)
	var is_right := is_equal_approx(found[3], found[0] * 0.8) and found[1] == 10.0
	is_right = is_right and found[4] == 20.0 and is_equal_approx(found[2], found[5])
	run._check("不太亮的手電筒：恐慌疊 20 層，只有直接傷害變少", is_right, str(found))


## 沒還的黃傘：倒戈 8 秒，再迷倒一個，前一個就回過神來。
func _check_umbrella() -> void:
	_begin()
	Story.worn[3] = GearItem.create(Gear.find_base(&"umbrella"))
	Story.accept(Commission.main(&"theo"))
	await run._open_dream()
	var foes := run._room.enemies().filter(func(foe: TdEnemy) -> bool: return not foe.is_guard)
	var first: TdEnemy = foes[0]
	var second: TdEnemy = foes[1]
	first.add_charm(100.0)
	var is_right := first.is_charmed() and is_equal_approx(first._charm_left, Damage.CHARM_TIME * 2.0)
	second.add_charm(100.0)
	first._tick_charm(0.02)
	is_right = is_right and second.is_charmed() and not first.is_charmed()
	run._check("沒還的黃傘：倒戈時間加倍，同時只有一個", is_right)


## 主線在自己的地圖；散客從開放的地圖裡抽。
func _check_places() -> void:
	_begin()
	Story.night = 1
	var rng := RandomNumberGenerator.new()
	var seen: Array[Dictionary] = []
	for who: StringName in [&"", &"ines", &"paul"]:
		if who != &"":
			_keep(&"", who)
		var found: Dictionary[StringName, bool] = {}
		for index: int in 60:
			found[Commission.random_one(rng, 1).place] = true
		seen.append(found)
	var is_right := seen[0].keys() == [&"chased"] and seen[1].size() == 2 and seen[2].size() == 3
	is_right = is_right and not seen[1].has(&"doors")
	run._check("散客的地圖：處理完主線客人的夢，才抽得到他的地圖", is_right, str(seen))
	is_right = true
	for job: Commission in [Commission.main(&"ines"), Commission.main(&"paul"), JobCheck.forge(1, [])]:
		if job.client_id == &"":
			job.place = &"doors"
		Story.accept(job)
		await run._open_dream()
		var room := run._room
		var want := load("res://data/dreams/%s/theme.tres" % job.place)
		is_right = is_right and room.theme == want and not room.has_failed
	var saved := Commission.new()
	saved.place = &"沒有這張"
	saved.tidy()
	is_right = is_right and saved.place == &"chased"
	saved.client_id = &"ines"
	saved.taken = 3
	saved.looted = ["a"]
	saved.tidy()
	is_right = is_right and saved.place == &"hospital" and saved.taken == 0
	is_right = is_right and saved.looted.is_empty()
	saved.taken = 2
	saved.tidy()
	is_right = is_right and saved.taken == 2
	run._check("主線進自己的地圖，散客進票上寫的地圖", is_right)


## 沒跟 Paul 說話就先接散客，回來他還在，介紹也沒有漏掉。
func _check_silent() -> void:
	_begin()
	_keep(&"", &"ines", 1)
	Story.refill_board()
	Story.accept(Story.board[0])
	Story.wake_up()
	await run._open_shop()
	var shop := run._shop
	await run._until(func() -> bool: return not shop.is_busy)
	var is_right := shop.guest_id == &"paul" and Story.offered == null
	await shop.interact(&"guest")
	is_right = is_right and Story.offered != null and Story.phase == Story.Phase.SLEEPING
	is_right = is_right and not Story.job.is_main and shop.portal.is_open()
	run._check("沒理 Paul 就先接散客，回來他還在等", is_right)
	_begin()
	_keep(&"", &"ines", 1)
	Story.visited_night = 0
	Story.refill_board()
	Story.accept(Story.board[0])
	Story.wake_up()
	await run._open_shop()
	shop = run._shop
	await run._until(func() -> bool: return not shop.is_busy)
	is_right = shop.guest_id == &"ines"
	await shop.interact(&"guest")
	await run._until(func() -> bool: return not shop.is_busy)
	is_right = is_right and shop.guest_id == &"paul" and Story.visited_night == 2
	is_right = is_right and Story.phase == Story.Phase.SLEEPING and shop.portal.is_open()
	run._check("沒理回訪的 Ines 就先接散客，回來她還在等，再來才是 Paul", is_right)


## 舊存檔清除過的主線，讀檔就補上那件東西；Theo 的碎屑一半是慾望。
func _check_old_things() -> void:
	_begin()
	_keep(&"", &"ines", 1).fate = DreamRecord.Fate.CLEARED
	Story.save_path = PATH
	Story.save()
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	run._clear_saves(PATH)
	Story.save_path = ""
	for entry: Dictionary in data["records"]:
		entry.erase("is_left")
		entry.erase("fought")
	var is_right := _legends() == 0 and Story._restore(data)
	is_right = is_right and _legends() == 1 and Story.worn[2].base.id == &"night_shoes_found"
	run._check("舊存檔清除過的主線，讀檔就補上撿到的那件", is_right)
	var desire := 0
	for index: int in 200:
		if Gear.shard_kind(39, index, Commission.shard_of(&"theo")) == &"desire":
			desire += 1
	run._check("Theo 的夢掉的碎屑，一半是慾望", desire > 80 and desire < 120, "%d" % desire)


func _owned() -> Array[StringName]:
	var found: Array[StringName] = []
	for item: GearItem in Story.bag + Story.worn:
		if item != null:
			found.append(item.base.id)
	return found


## 錯過的技能在改造台用錢學，放下燈的半價；收押的不用買。
func _check_missed() -> void:
	_begin()
	for who: StringName in Commission.MAINS:
		_keep(&"", who)
	var is_right := Lessons.missing().is_empty() and Lessons.known().size() == 7
	for record: DreamRecord in Story.records:
		record.fate = DreamRecord.Fate.CLEARED
	Story.refill_board()
	var ids: Array[StringName] = [
		&"chase", &"teeth", &"whisper", &"alarm", &"bus", &"draw", &"crash",
	]
	is_right = is_right and Lessons.missing() == ids and Story.board.size() == 3
	run._check("收押的不用買；清除之後七招都買得到，牆上不再貼補技能的單", is_right)
	var full: Array[int] = []
	var half: Array[int] = []
	is_right = true
	for turn: int in 3:
		# 清除、放下燈、烙印之後才還的。
		for record: DreamRecord in Story.records:
			record.fate = DreamRecord.Fate.CLEARED if turn == 0 else DreamRecord.Fate.RETURNED
			record.is_left = turn == 2
		var prices: Array[int] = []
		for id: StringName in ids:
			prices.append(Lessons.price_of(id, Lessons.is_half(id)))
		if turn == 1:
			half = prices
		else:
			is_right = is_right and (full.is_empty() or full == prices)
			full = prices
	is_right = is_right and full == [180, 207, 234, 261, 288, 342, 369]
	is_right = is_right and half == [90, 104, 117, 131, 144, 171, 185]
	run._check("學一招的價錢，放下燈半價，烙印後才還的照原價", is_right, "%s %s" % [full, half])
	Story.money = 180 + 206
	is_right = Lessons.learn(&"chase") and Story.money == 206 and not Lessons.learn(&"chase")
	is_right = is_right and not Lessons.learn(&"teeth") and Story.money == 206
	is_right = is_right and not Lessons.learn(&"bell") and Links.has_skill(&"chase")
	is_right = is_right and Story.kept().is_empty() and not Links.has_skill(&"teeth")
	run._check("錢不夠、學過的、沒遇過的都買不了，不會多扣錢", is_right)
	run._clear_saves(PATH)
	Story.save_path = PATH
	Links.equip(&"chase", 1)
	var saved := FileAccess.get_file_as_string(PATH)
	Story.reset()
	is_right = Story.learned.is_empty() and Story.load_game()
	is_right = is_right and Story.learned == [&"chase"] and Story.equipped[1] == &"chase"
	var broken: Dictionary = JSON.parse_string(saved)
	broken["learned"] = ["bell", 7, "chase", "chase", "沒有"]
	run._put(PATH, JSON.stringify(broken))
	is_right = is_right and Story.load_game() and Story.learned == [&"chase"]
	# 這一版之前的存檔沒有這一欄，牆上可能還有補技能的單。
	broken.erase("learned")
	broken["board"][0]["gift"] = "teeth"
	run._put(PATH, JSON.stringify(broken))
	is_right = is_right and Story.load_game() and Story.learned.is_empty()
	Story.refill_board()
	is_right = is_right and Story.board.size() == 3 and Story.board.all(
		func(job: Commission) -> bool: return Links.find(job.gift) != null
	)
	run._check("學會的招會存檔，舊存檔和壞掉的也讀得回來", is_right)
	run._clear_saves(PATH)
	Story.save_path = ""
	_check_teacher()


## 舊存檔裡教技能的散客夢照樣算數。
func _check_teacher() -> void:
	_begin()
	_keep(&"", &"ines")
	var teacher: DreamRecord = Story.kept()[0]
	Links.equip(&"chase", 1)
	Shelf.store(teacher)
	var is_right := Story.equipped == Links.BASICS and Lessons.missing().is_empty()
	Shelf.lift(teacher)
	Shelf.scatter(teacher)
	is_right = is_right and Lessons.missing() == [&"chase"] and not Lessons.is_half(&"chase")
	Story.records[0].fate = DreamRecord.Fate.CLEARED
	_keep(&"chase")
	is_right = is_right and Lessons.missing().is_empty() and Links.has_skill(&"chase")
	run._check("教技能的夢收走，按鍵換回基礎技能；打散了才要買", is_right)


## 黑影蔓延沒有主線會教，打得夠深才會有散客夢到。
func _check_wild() -> void:
	_begin()
	Story.depth = 2
	var is_right := Lessons.missing().is_empty()
	Story.depth = 3
	is_right = is_right and Lessons.missing() == [&"shadow"]
	Story.money = 234
	is_right = is_right and Lessons.learn(&"shadow") and Story.money == 0
	run._check("打完第 3 階，黑影蔓延買得到", is_right)
	run._clear_saves(PATH)
	Story.save_path = PATH
	_keep(&"shadow")
	Links.equip(&"shadow", 2)
	Links.equip(&"ticket", 2)
	is_right = Story.equipped == [&"shadow", &"bell", &"ticket"]
	Story.reset()
	is_right = is_right and Story.load_game() and Story.equipped == [&"shadow", &"bell", &"ticket"]
	is_right = is_right and Story.kept()[0].gift == &"shadow"
	# 這一版之前的存檔沒有這一欄。
	var text := FileAccess.get_file_as_string(PATH)
	run._put(PATH, text.replace("\"equipped\"", "\"a\""))
	Story.reset()
	is_right = is_right and Story.load_game() and Story.equipped == Links.BASICS
	var broken: Dictionary = JSON.parse_string(text)
	broken["equipped"] = ["bell", 7, "bell"]
	run._put(PATH, JSON.stringify(broken))
	Story.reset()
	is_right = is_right and Story.load_game() and Story.equipped == [&"bell", &"ticket", &"stamp"]
	run._check("裝在哪個按鍵會存檔，壞掉的換回基礎技能", is_right, str(Story.equipped))
	run._clear_saves(PATH)
	Story.save_path = ""


## 主線的傳奇每件兩種：一定拿得到，同一對永遠只有一件，重開也在。
func _check_legends() -> void:
	_begin()
	var is_right := true
	var pairs: Dictionary[StringName, int] = {}
	for base: GearBase in Gear.RULES.bases:
		if base.is_legend:
			pairs[base.pair] = pairs.get(base.pair, 0) + (10 if base.is_gift else 1)
	var mains := Commission.MAINS.keys().filter(
		func(who: StringName) -> bool: return Commission.legend_of(who) != &"")
	is_right = pairs.size() == mains.size() and pairs.values().all(
		func(sum: int) -> bool: return sum == 11
	)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for index: int in 500:
		is_right = is_right and not _has_legend(Gear.drops(rng, 10, false, true))
	run._check("每位客人的傳奇都有撿到的和送的兩種，一般敵人不會掉", is_right, str(pairs))
	# 鞋穿著別的，木箱也滿了，東西還是一件都不能少。
	Story.worn[2] = GearCheck.forge(&"lace", [])
	while Story.bag.size() < Gear.RULES.bag_size:
		Story.bag.append(GearCheck.forge(&"ring", []))
	for index: int in mains.size():
		_keep(&"", mains[index], index + 1).fought = 20 + index
	Story.night = mains.size() + 1
	Story.save_path = PATH
	Shelf.hand_over()
	Shelf.hand_over()
	is_right = _legends() == mains.size() and _gifts() == 0
	Story.save()
	Story.reset()
	is_right = is_right and Story.load_game() and _legends() == mains.size()
	is_right = is_right and Story.worn[2].base.id == &"lace" and Story.records[1].fought == 21
	run._clear_saves(PATH)
	Story.save_path = ""
	run._check("木箱滿了、重開，八件傳奇都在，不會變兩件", is_right, "%d" % _legends())
	# Walt 的還沒烙印，還回去換成他送的；Ines 的已經烙印，還是撿到的；Paul 打散，不變。
	Story.night = 6
	for step: Array in [[4, LinkView.RETURN], [0, LinkView.RETURN], [1, LinkView.SCATTER]]:
		var view := LinkView.new()
		view.act = step[1]
		view._is_sure = true
		view._do_act(Story.records[step[0]])
		view.free()
	is_right = _legends() == mains.size() and _gifts() == 1
	is_right = is_right and _owned().has(&"uncut") and _owned().has(&"night_shoes_found")
	is_right = is_right and _owned().has(&"milk_tooth")
	var said := GearView.words_of(GearItem.create(Gear.find_base(&"uncut")))
	is_right = is_right and "第 5 晚，你和牠打了 24 秒。" in said
	run._check("事後還夢才換成他送的，烙印和打散不換；傳奇上寫著打了幾秒", is_right, str(said))


func _gifts() -> int:
	return (Story.worn + Story.bag).filter(
		func(item: GearItem) -> bool: return item != null and item.base.is_gift
	).size()


func _legends() -> int:
	return (Story.worn + Story.bag).filter(
		func(item: GearItem) -> bool: return item != null and item.base.is_legend
	).size()


func _has_legend(found: Array[GearItem]) -> bool:
	return found.any(func(item: GearItem) -> bool: return item.base.is_legend)


## 真的按鍵：往上選到招式，按 E 就裝到 E；已經裝別格的會對調，揮打不能換。
func _check_keys() -> void:
	_begin()
	Story.night = 3
	_keep(&"", &"ines", 1)
	_keep(&"teeth")
	_keep(&"shadow")
	_keep(&"whisper")
	_keep(&"again")
	await run._open_shop()
	await run._until(func() -> bool: return not run._shop.is_busy)
	var rack := run._shop.rack
	run._shop.interact(&"shelf")
	await run._seconds(0.5)
	await _keys([KEY_W, KEY_Q])
	var is_right := rack.is_keying and Story.equipped == Links.BASICS and rack._refusal != ""
	# 揮打、當票、鈴、章，第五個是貼背追擊。
	await _keys([KEY_D, KEY_D, KEY_D, KEY_D, KEY_E])
	is_right = is_right and Story.equipped == [&"ticket", &"bell", &"chase"]
	await _keys([KEY_Q])
	is_right = is_right and Story.equipped == [&"ticket", &"chase", &"bell"]
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_RIGHT
	click.pressed = true
	click.position = rack._skill_box(Links.skills().find(&"shadow")).get_center()
	rack.handle(click)
	is_right = is_right and Story.equipped == [&"shadow", &"chase", &"bell"] and rack.visible
	await run._seconds(0.5)
	await run._shot("28_keys")
	# 滑鼠不在招式上，按右鍵不會裝。
	rack.slot = 0
	click.position = Vector2(320, 340)
	rack.handle(click)
	is_right = is_right and rack._refusal == "" and Story.equipped[0] == &"shadow"
	# 扳機按一次只裝一次：放開途中換到別招，不會把別招也裝上。
	for pair: Array in [[1.0, &"stamp"], [0.8, &"ticket"], [0.4, &"ticket"], [0.0, &"ticket"]]:
		var pull := InputEventJoypadMotion.new()
		pull.axis = JOY_AXIS_TRIGGER_RIGHT
		pull.axis_value = pair[0]
		rack.slot = Links.skills().find(pair[1])
		rack.handle(pull)
	is_right = is_right and Story.equipped == [&"shadow", &"chase", &"stamp"]
	Links.equip(&"bell", 2)
	await _keys([KEY_S])
	is_right = is_right and not rack.is_keying and rack.visible
	run._check("在架子上按哪個鍵，就把招式裝到哪個鍵", is_right, str(Story.equipped))
	await _keys([KEY_ESCAPE])
	Story.refill_board()
	Story.accept(Story.board[0])
	await run._open_dream()
	var names := run._room.player.skills.map(func(skill: Skill) -> StringName: return skill.data.id)
	run._check("裝好的三招帶得進夢裡", names == [&"shadow", &"chase", &"bell"], str(names))
	# 木箱滿了，一般的留在地上，傳奇還是收得下。
	var room := run._room
	for index: int in Gear.RULES.bag_size:
		Story.bag.append(GearItem.create(Gear.find_base(&"ring")))
	for id: StringName in [&"ring", &"milk_tooth"]:
		var loot := TdLoot.create(GearItem.create(Gear.find_base(id)), id, room.player.ground)
		room.world.add_child(loot)
		room._take_loot(loot)
	var is_kept := not room.story.loot.has("ring") and room.story.loot.has("milk_tooth")
	run._check("木箱滿了，傳奇還是撿得起來", is_kept)


## 觸發輔助的接法：什麼時候不能接、指定的招離開架子或裝上按鍵就拆、會存檔。
func _check_trigger_rules() -> void:
	_begin()
	var gem := _keep(&"on_crit")
	var is_right := Links.refusal(gem, &"ticket") == "沒有招可以觸發，要留一招不裝在按鍵上"
	var teeth := _keep(&"teeth")
	_keep(&"", &"ines")
	_keep(&"shadow")
	# 會帶著人移動的追擊不能被觸發。
	is_right = is_right and Links.targets_of(gem, &"ticket") == [&"teeth", &"shadow"]
	# 主技能要裝在按鍵上才算。
	is_right = is_right and "按鍵" in Links.refusal(gem, &"shadow")
	Links.equip(&"shadow", 1)
	is_right = is_right and "爆擊" in Links.refusal(gem, &"shadow")
	Links.equip(&"bell", 1)
	is_right = is_right and not Links.toggle(gem, &"ticket")
	is_right = is_right and not Links.toggle(gem, &"ticket", &"chase")
	is_right = is_right and Links.toggle(gem, &"ticket", &"teeth")
	var other := _keep(&"on_kill")
	is_right = is_right and Links.refusal(other, &"ticket") == "一招只能接一顆觸發"
	is_right = is_right and "不能再觸發" in Links.refusal(other, &"teeth")
	is_right = is_right and Links.targets_of(other, &"bell") == [&"shadow"]
	run._check("觸發輔助：一招一顆、不能連環、追擊不能被觸發", is_right)
	run._clear_saves(PATH)
	Story.save_path = PATH
	Story.save()
	Story.reset()
	is_right = Story.load_game() and Links.sets()[&"ticket"].aims == &"teeth"
	Links.equip(&"teeth", 1)
	is_right = is_right and Links.sets().is_empty() and Links.aimed_by(&"teeth") == null
	Links.equip(&"bell", 1)
	# 主技能從按鍵換下來，也會拆。
	gem = Story.kept()[0]
	is_right = is_right and Links.toggle(gem, &"ticket", &"teeth")
	Links.equip(&"shadow", 0)
	is_right = is_right and gem.linked == &""
	Links.equip(&"ticket", 0)
	teeth = Story.kept()[1]
	is_right = is_right and Links.toggle(gem, &"ticket", &"teeth")
	Shelf.store(teeth)
	is_right = is_right and gem.linked == &"" and gem.aims == &""
	run._check("觸發的接法會存檔，那招裝上按鍵或收走就拆下來", is_right)
	run._clear_saves(PATH)
	Story.save_path = ""
	_begin()
	var rng := RandomNumberGenerator.new()
	is_right = true
	for index: int in 40:
		is_right = is_right and Links.find(Links.next_gift(rng)).trigger == &""
	_keep(&"teeth")
	var seen: Dictionary[StringName, bool] = {}
	for index: int in 13:
		var gift := Links.next_gift(rng)
		# 一般的四種先各出一顆，才開始混著出觸發。
		is_right = is_right and (index >= 4 or Links.find(gift).trigger == &"")
		seen[gift] = true
		_keep(gift)
	run._check("學會第一招之後，九種輔助都會出", is_right and seen.size() == 9, str(seen.size()))


## 真的按鍵：挑觸發輔助、挑主技能、再挑要放哪一招；取消一次只退一步。
func _check_trigger_rack() -> void:
	_begin()
	Story.night = 3
	var gem := _keep(&"on_crit")
	_keep(&"teeth")
	_keep(&"shadow")
	await run._open_shop()
	await run._until(func() -> bool: return not run._shop.is_busy)
	var rack := run._shop.rack
	run._shop.interact(&"shelf")
	await run._seconds(0.5)
	# 揮打、當票：選當票當主技能。
	await _keys([KEY_F, KEY_D, KEY_F])
	var is_right := rack.is_aiming and rack.main == &"ticket" and gem.linked == &""
	await run._seconds(0.3)
	await run._shot("29_aim")
	await _keys([KEY_A, KEY_F])
	is_right = is_right and rack.is_aiming and gem.linked == &""
	await _keys([KEY_ESCAPE])
	is_right = is_right and rack.is_placing and not rack.is_aiming and rack.slot == 1
	await _keys([KEY_F, KEY_D, KEY_F])
	is_right = is_right and not rack.is_placing and gem.linked == &"ticket" and gem.aims == &"shadow"
	await run._seconds(0.5)
	await run._shot("30_aimed")
	run._check("在架子上兩步接好觸發", is_right, "%s %s" % [gem.linked, gem.aims])
	await _keys([KEY_ESCAPE])
	Story.refill_board()
	Story.accept(Story.board[0])
	await run._open_dream()
	var triggers := run._room.player.triggers
	is_right = triggers.size() == 1 and triggers[0].skill.data.id == &"shadow"
	run._check("接好的觸發帶得進夢裡", is_right and triggers[0].skill.is_triggered)
	await run._seconds(1.0)
	await run._shot("31_hud")


## 熟客的夢押滿三晚：技能多一條規則，她再來一次；只有架上、這趟用得到的才帶進夢裡。
func _check_brand() -> void:
	_begin()
	var ines := _keep(&"", &"ines")
	ines.night = 1
	var paul := _keep(&"", &"paul")
	paul.night = 1
	Story.night = 3
	var is_right := Shelf.branded().is_empty() and not Shelf.is_branded(&"ines")
	Story.night = 4
	is_right = is_right and Shelf.branded() == [&"chase"] and Shelf.is_branded(&"ines")
	Shelf.store(ines)
	is_right = is_right and Shelf.branded().is_empty() and Shelf.is_branded(&"ines")
	Shelf.lift(ines)
	run._check("押滿三晚才烙印，收進庫房就不生效，不是熟客的不會", is_right)
	Story.visited_night = 0
	Story.phase = Story.Phase.FREE
	await run._open_shop()
	await run._until(func() -> bool: return run._shop.guest != null and not run._shop.is_busy)
	is_right = run._shop.guest_id == &"ines"
	run._shop.interact(&"shelf")
	await run._seconds(0.4)
	is_right = is_right and "不回頭" in run._shop.rack.words()
	await run._shot("32_brand")
	await _keys([KEY_ESCAPE])
	run._check("烙印那晚 Ines 會來，架子上寫著新的規則", is_right, run._shop.guest_id)
	# 話說到一半才把夢還她，她說的是還了之後的話。
	var kept := StoryLines.visit(4, DreamRecord.Fate.KEPT)[-1].text
	var given := StoryLines.visit(4, DreamRecord.Fate.RETURNED)[-1].text
	run._check("第四晚還了夢，Ines 不會說烙印的話", "不再回頭" in kept and "不太記得" in given)
	Shelf.scatter(ines)
	await run._open_shop()
	await run._until(func() -> bool: return not run._shop.is_busy)
	is_right = run._shop.guest_id != &"ines"
	_begin()
	ines = _keep(&"", &"ines")
	ines.night = 1
	Story.night = 4
	Story.refill_board()
	Story.accept(Story.board[0])
	await run._open_dream()
	is_right = is_right and run._room.player.branded.is_empty()
	Links.equip(&"chase", 0)
	await run._open_dream()
	is_right = is_right and run._room.player.branded == [&"chase"]
	run._check("裝在按鍵上的烙印才帶進夢裡，沒押著就不來", is_right)
	var pause := InputEventAction.new()
	pause.action = &"cancel"
	pause.pressed = true
	run._room.get_viewport().push_input(pause)
	is_right = run.get_tree().paused
	run._room.get_viewport().push_input(pause)
	is_right = is_right and not run.get_tree().paused
	run._room.get_viewport().push_input(pause)
	run._close()
	await run.get_tree().process_frame
	run._check("夢裡按 Esc 暫停，再按繼續，離開場景不會卡住", is_right and not run.get_tree().paused)
