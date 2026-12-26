extends Node
## 整趟的進度：第幾晚、手上哪張委託、每個夢的去留。自動載入，名稱是 Story。
## 每次有進展就自動存檔。夢裡打到一半關掉，會回到入夢之前。

signal travelled(path: String)

## 開場、等客人、當票放在櫃台上、客人睡著了、選夢的去留、沒有主線時自由接單。
## 第九晚多兩段：從 Ines 的眼睛看那一晚、要不要在當票上簽名。
enum Phase { OPENING, WAITING, OFFERED, SLEEPING, CHOOSING, FREE, MEMORY, SIGNING }

const SHOP := "res://scenes/shop.tscn"
const DREAM := "res://scenes/topdown_test.tscn"
const OVERTURE := "res://scenes/overture.tscn"
const PROLOGUE := "res://scenes/prologue.tscn"
const WARD := "res://scenes/ward.tscn"
const ENDING := "res://scenes/ending.tscn"
## 主線有幾晚。最後一晚看完結局，還是停在這一晚。
const LAST_NIGHT := 10
## 還沒有開場的舊存檔，用這個秒數。
const HELD := 23.4
const MAIN_PAY := 120
const RANDOM_PAY := 60
const RETURN_SHARDS := 10
const SHELF_SIZE := 12
const UPGRADES := preload("res://data/upgrades.tres")
const LANTERN := &"lantern"
## 要存的欄位。委託和紀錄是物件，另外處理。
const SAVED: Array[StringName] = [
	&"phase", &"night", &"money", &"talent_points", &"rings", &"visited_night",
	&"depth", &"given_up", &"equipped", &"tapes", &"learned", &"held", &"endings",
	&"terrain", &"met",
]
const JOB_SAVED: Array[StringName] = [
	&"client", &"client_id", &"dream", &"note", &"is_main", &"map_seed", &"number", &"taken",
	&"gift", &"looted", &"tier", &"affixes", &"place", &"is_punched",
	&"verdict", &"fought",
]
const RECORD_SAVED: Array[StringName] = [
	&"client", &"client_id", &"dream", &"is_main", &"fate", &"night", &"gift",
	&"linked", &"aims", &"stored", &"worth", &"is_left", &"fought",
]

var phase := Phase.OPENING
var night := 1
var job: Commission
## 牆上的散客單。
var board: Array[Commission] = []
## 客人當面遞過來、還沒簽的那張。
var offered: Commission
var records: Array[DreamRecord] = []
var money := 0
## 每種碎屑有幾個。
var bits: Dictionary[StringName, int] = {}
var shards: int:
	get:
		return bits.values().reduce(func(sum: int, one: int) -> int: return sum + one, 0)
## 木箱裡的裝備，和身上穿的。身上照 Gear.PLACES 的順序，空的是 null。
var bag: Array[GearItem] = []
var worn: Array[GearItem] = []
## 還沒用掉的天賦點。
var talent_points := 0
var talents := Talents.new()
## 基礎技能幾級，沒寫的就是 1 級。
var levels: Dictionary[StringName, int] = {}
## 剛從夢裡驚醒。
var just_woke := false
## 電話響了幾聲。沒有人接。
var rings := 0
## 熟客最近一次來訪是第幾晚，重開遊戲才不會又來一次。
var visited_night := 0
## 右鍵、Q、E 各裝哪一招。
var equipped: Array = Links.BASICS.duplicate()
## 在改造台花錢學會的技能，不佔架子。
var learned: Array = []
## 做完過最高第幾階的單子。
var depth := 0
## 退掉過幾張單子。補單的亂數跟著它變，退掉的那張才不會原樣再出現。
var given_up := 0
## 打倒每一隻王的最後那段，玩家怎麼走、怎麼打。第九晚會用到，寫法看 TdTape.pack()。
var tapes := {}
## 開場按住「擋住他」撐了幾秒。後面每次出現都是玩家自己的數字。
var held := 0.0
## 看過哪些結局：home 回家、keeper 掌櫃、again 再當一次。
var endings: Array = []
## 遇過哪幾種地圖專屬的怪。第一次才跳名稱和提示。
var met: Array = []
## 上一次入夢用的地形種子。每次進去都換一張。
var terrain := 0
## 現在要演哪一個結局。演出不會動到存檔。
var ending := &""
## 這一晚賺到的，結算用。
var last_record: DreamRecord
## 這次開遊戲問過要不要接著玩了。
var is_started := false
## 存檔是比較新的遊戲存的，這版讀不了。
var is_too_new := false
## 存在哪裡，空的就是不存。
var save_path := "user://save.json"
## 檢查和錄影時不能碰到玩家的存檔。
var is_testing := false:
	set(value):
		is_testing = value
		save_path = ""
## 錄影時整段都用高解析度，影片大小才不會變。
var is_filming := false


func _init() -> void:
	worn.resize(Gear.PLACES.size())
	# 從 tests/ 開的場景一律不存檔，臨時寫的量測腳本忘了設 is_testing 也不會蓋掉玩家的進度。
	for word: String in OS.get_cmdline_args():
		if word.contains("tests/"):
			save_path = ""


func reset() -> void:
	phase = Phase.OPENING
	night = 1
	job = null
	offered = null
	board.clear()
	records.clear()
	money = 0
	bits = {}
	bag = []
	worn = []
	worn.resize(Gear.PLACES.size())
	talent_points = 0
	levels.clear()
	# 換一份新的，夢裡拿著的那份才不會跟著變。
	talents = Talents.new()
	just_woke = false
	rings = 0
	visited_night = 0
	depth = 0
	given_up = 0
	tapes = {}
	learned = []
	held = 0.0
	terrain = randi() % 1000
	endings = []
	met = []
	ending = &""
	equipped = Links.BASICS.duplicate()
	last_record = null


func save() -> void:
	if save_path == "":
		return
	var data := SaveFile.pack(self, SAVED)
	data["levels"] = levels
	data["talents"] = talents.taken
	data["bits"] = bits
	data["bag"] = bag.map(_pack_gear)
	data["worn"] = worn.map(_pack_gear)
	data["job"] = _pack_job(job)
	data["offered"] = _pack_job(offered)
	data["board"] = board.map(_pack_job)
	data["records"] = records.map(
		func(record: DreamRecord) -> Dictionary: return SaveFile.pack(record, RECORD_SAVED)
	)
	SaveFile.write(save_path, data)


## 讀上次的進度，回傳有沒有讀到。
func load_game() -> bool:
	if save_path == "":
		return false
	var found := SaveFile.read(save_path, _restore)
	is_too_new = found == SaveFile.Found.TOO_NEW
	if found != SaveFile.Found.LOADED:
		reset()
		return false
	# 主線的夢處理完，天還沒亮就關掉：那一晚已經沒事可做，直接到下一晚。
	if phase == Phase.FREE and not records.is_empty():
		if records.back().is_main and records.back().night == night:
			next_night()
	return true


func _pack_gear(item: GearItem) -> Dictionary:
	return {} if item == null else item.pack()


func _pack_job(from: Commission) -> Dictionary:
	return {} if from == null else SaveFile.pack(from, JOB_SAVED)


func _unpack_job(data: Variant) -> Commission:
	if not data is Dictionary or data.is_empty():
		return null
	var found := Commission.new()
	if not SaveFile.unpack(found, JOB_SAVED, data):
		return null
	found.tidy()
	return found


## 內容不合理就回傳假，會改讀上一次的那份。
func _restore(data: Dictionary) -> bool:
	reset()
	if not SaveFile.unpack(self, SAVED, data) or phase not in Phase.values():
		return false
	job = _unpack_job(data.get("job"))
	offered = _unpack_job(data.get("offered"))
	var lists: Array[Variant] = [data.get("board"), data.get("records")]
	var saved_levels: Variant = data.get("levels")
	if not (lists[0] is Array and lists[1] is Array and saved_levels is Dictionary):
		return false
	for ticket: Variant in lists[0]:
		var found := _unpack_job(ticket)
		if found != null:
			board.append(found)
	var saved_talents: Variant = data.get("talents", [])
	var is_good := saved_talents is Array
	if is_good:
		talents.restore(saved_talents)
	for entry: Variant in lists[1]:
		var record := DreamRecord.new()
		is_good = is_good and entry is Dictionary
		is_good = is_good and SaveFile.unpack(record, RECORD_SAVED, entry)
		is_good = is_good and record.fate in DreamRecord.Fate.values()
		records.append(record)
	for id: String in saved_levels:
		is_good = is_good and saved_levels[id] is float
		if is_good:
			levels[StringName(id)] = clampi(int(saved_levels[id]), 1, UPGRADES.max_level)
	if held <= 0.0 and phase != Phase.OPENING:
		held = HELD
	# 還沒有階級的舊存檔：做過單子就算打完第 1 階。
	depth = clampi(depth, mini(records.size(), 1), Commission.RULES.most_tier)
	is_good = is_good and _restore_gear(data)
	if is_good:
		Shelf.hand_over()
		Links.tidy()
	# 該有單子的時候沒有單子，這份就不能用。
	is_good = is_good and (offered != null or phase != Phase.OFFERED)
	return is_good and (job != null or phase not in [Phase.SLEEPING, Phase.CHOOSING])


func _restore_gear(data: Dictionary) -> bool:
	if not data.has("worn"):
		# 還沒有裝備的舊存檔：碎屑平分成四種，夜班鞋直接穿上。
		for index: int in int(data.get("shards", 0.0)):
			Gear.give_shard(Gear.SHARDS[index % Gear.SHARDS.size()])
		if data.get("has_shoes", false):
			Gear.give_legend(&"night_shoes", true)
		return true
	var saved: Array[Variant] = [data.get("bits"), data.get("bag"), data["worn"]]
	if not (saved[0] is Dictionary and saved[1] is Array and saved[2] is Array):
		return false
	for kind: StringName in Gear.SHARDS:
		var count: Variant = saved[0].get(String(kind), 0.0)
		if not count is float:
			return false
		bits[kind] = maxi(int(count), 0)
	for entry: Variant in saved[1]:
		var item := GearItem.unpack(entry)
		if item != null:
			bag.append(item)
	for slot: int in mini(saved[2].size(), worn.size()):
		var item := GearItem.unpack(saved[2][slot])
		if item != null and item.base.place == Gear.PLACES[slot]:
			worn[slot] = item
	return true


func level_of(id: StringName) -> int:
	return levels.get(id, 1)


## 花錢升一級，錢不夠或滿級就回傳假。
func upgrade(id: StringName) -> bool:
	var level := level_of(id)
	if level >= UPGRADES.max_level or money < UPGRADES.cost(level):
		return false
	money -= UPGRADES.cost(level)
	levels[id] = level + 1
	save()
	return true


func is_dreaming() -> bool:
	return job != null and phase == Phase.SLEEPING


func offer(new_job: Commission) -> void:
	offered = new_job
	# 散客還在諮詢室睡著的時候也能先聽他說，不能把那個夢弄丟。
	if phase != Phase.SLEEPING:
		phase = Phase.OFFERED
	save()


func accept(new_job: Commission) -> void:
	job = new_job
	board.erase(new_job)
	# 先接散客單的話，櫃台前的客人還在等。
	if new_job.is_main:
		offered = null
	phase = Phase.SLEEPING
	save()


## 打不過就退掉，不會卡在同一張。撿到的已經拿到了，留著。
func give_up() -> void:
	given_up += 1
	job = null
	phase = Phase.FREE
	just_woke = false
	refill_board()
	save()


func enter_dream() -> void:
	just_woke = false
	set_crisp(false)
	travel(DREAM)


## 睡意歸零：單子還在，可以再進去一次。
func wake_up() -> void:
	just_woke = true
	save()
	travel(SHOP)


## 同一張單重打時，撿過的不再算一次。
func take_shards(found: int) -> void:
	for index: int in range(job.taken, found):
		Gear.give_shard(Gear.shard_kind(job.map_seed, index, Commission.shard_of(job.client_id)))
	job.taken = maxi(job.taken, found)


## 打倒王，帶著夢回來。
func finish_dream(found: int) -> void:
	take_shards(found)
	phase = Phase.CHOOSING
	save()
	travel(SHOP)


## kind 是歸還散客時選的碎屑。
func settle(fate: DreamRecord.Fate, kind: StringName = &"") -> DreamRecord:
	var record := DreamRecord.new()
	record.client = job.client
	record.client_id = job.client_id
	record.dream = job.dream
	record.is_main = job.is_main
	record.fate = fate
	record.gift = job.gift
	record.night = night
	record.worth = job.returned()
	record.fought = job.fought
	record.points = talents.gain(job.is_main, fate)
	talent_points += record.points
	records.append(record)
	last_record = record
	if job.tier > depth:
		depth = job.tier
		record.opened = depth + 1 if depth < Commission.RULES.most_tier else 0
	match fate:
		DreamRecord.Fate.CLEARED:
			record.earned = job.pay()
			money += record.earned
		DreamRecord.Fate.KEPT:
			# 架子放不下就先進庫房。
			var is_apart := record.client_id in LateLines.NO_CHOICE
			record.stored = is_apart or kept().size() > SHELF_SIZE
		DreamRecord.Fate.RETURNED:
			record.earned = record.worth
	job = null
	phase = Phase.FREE
	if record.is_main and record.client_id == LateLines.FORMER:
		# 天還沒亮。這時候關掉遊戲，回來要接著看完那一晚。
		phase = Phase.MEMORY
	if fate == DreamRecord.Fate.RETURNED:
		Shelf.give_back(record, kind)
	Shelf.hand_over()
	save()
	return record


func next_night() -> void:
	night = mini(night + 1, LAST_NIGHT)
	rings = 0
	phase = Phase.FREE
	last_record = null
	save()


func fate_of(client_id: StringName) -> int:
	for record: DreamRecord in records:
		if record.client_id == client_id:
			return record.fate
	return -1


## 架子上的夢。庫房裡的在 Shelf.stored()。
func kept() -> Array[DreamRecord]:
	var found: Array[DreamRecord] = []
	for record: DreamRecord in records:
		if record.fate == DreamRecord.Fate.KEPT and not record.stored:
			found.append(record)
	return found


func refill_board() -> void:
	var rng := RandomNumberGenerator.new()
	var past := records.size() + given_up
	rng.seed = hash([night, records.size(), 7 + given_up])
	var top := mini(depth + 1, Commission.RULES.most_tier)
	# 牆上放太久的跟著變深，不會被做不完的舊單子佔住。用碎屑改過的詞綴留著。
	for ticket: Commission in board:
		ticket.deepen(top - 2, rng)
	# 舊存檔的牆上還有補技能的單子，現在改成在改造台買。
	var plain: Array[Commission] = board.filter(
		func(ticket: Commission) -> bool: return Links.skill_of(ticket.gift) == null
	)
	while plain.size() < 3:
		var tier := Commission.next_tier(rng, plain, top)
		var found := Commission.random_one(rng, 418 + past * 3 + plain.size(), tier)
		found.gift = Links.next_gift(rng)
		plain.append(found)
		# 下一張要裝哪一顆，會看牆上已經有什麼。
		board.append(found)
	# 舊存檔的三張可能都不夠深。
	if plain.all(func(ticket: Commission) -> bool: return ticket.tier < top):
		plain[-1].deepen(top, rng)
	board.assign(plain)


## 鋪子裡的字和立繪用螢幕的解析度畫，夢裡維持低解析度的像素。
func set_crisp(value: bool) -> void:
	var mode := Window.CONTENT_SCALE_MODE_VIEWPORT
	if value or is_filming:
		mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	get_window().content_scale_mode = mode


func travel(path: String) -> void:
	travelled.emit(path)
	if not is_testing:
		get_tree().change_scene_to_file.call_deferred(path)
