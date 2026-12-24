extends Node
## 整趟的進度：第幾晚、手上哪張委託、每個夢的去留。自動載入，名稱是 Story。
## 目前只記在記憶體裡，關掉遊戲就從第一晚重來。

signal travelled(path: String)

## 開場、等客人、當票放在櫃台上、客人睡著了、選夢的去留、沒有主線時自由接單。
enum Phase { OPENING, WAITING, OFFERED, SLEEPING, CHOOSING, FREE }

const SHOP := "res://scenes/shop.tscn"
const DREAM := "res://scenes/topdown_test.tscn"
const MAIN_PAY := 120
const RANDOM_PAY := 60
const RETURN_SHARDS := 10
const SHELF_SIZE := 12

var phase := Phase.OPENING
var night := 1
var job: Commission
## 牆上的散客單。
var board: Array[Commission] = []
## 客人當面遞過來、還沒簽的那張。
var offered: Commission
var records: Array[DreamRecord] = []
var money := 0
var shards := 0
var talent_points := 0
## 收押 Ines 的夢才會有。
var has_chase := false
## 把 Ines 的夢還回去才會有。
var has_shoes := false
## 剛從夢裡驚醒。
var just_woke := false
## 電話響了幾聲。沒有人接。
var rings := 0
## 這一晚賺到的，結算用。
var last_record: DreamRecord
var is_testing := false
## 錄影時整段都用高解析度，影片大小才不會變。
var is_filming := false


func reset() -> void:
	phase = Phase.OPENING
	night = 1
	job = null
	offered = null
	board.clear()
	records.clear()
	money = 0
	shards = 0
	talent_points = 0
	has_chase = false
	has_shoes = false
	just_woke = false
	rings = 0
	last_record = null


func is_dreaming() -> bool:
	return job != null and phase == Phase.SLEEPING


func offer(new_job: Commission) -> void:
	offered = new_job
	phase = Phase.OFFERED


func accept(new_job: Commission) -> void:
	job = new_job
	board.erase(new_job)
	offered = null
	phase = Phase.SLEEPING


func enter_dream() -> void:
	just_woke = false
	set_crisp(false)
	travel(DREAM)


## 睡意歸零：單子還在，可以再進去一次。
func wake_up() -> void:
	just_woke = true
	travel(SHOP)


## 同一張單重打時，撿過的不再算一次。
func take_shards(found: int) -> void:
	shards += maxi(found - job.taken, 0)
	job.taken = maxi(job.taken, found)


## 打倒王，帶著夢回來。
func finish_dream(found: int) -> void:
	take_shards(found)
	phase = Phase.CHOOSING
	travel(SHOP)


func settle(fate: DreamRecord.Fate) -> DreamRecord:
	var record := DreamRecord.new()
	record.client = job.client
	record.client_id = job.client_id
	record.dream = job.dream
	record.is_main = job.is_main
	record.fate = fate
	record.night = night
	records.append(record)
	last_record = record
	match fate:
		DreamRecord.Fate.CLEARED:
			money += MAIN_PAY if job.is_main else RANDOM_PAY
			talent_points += 1 if job.is_main else 0
		DreamRecord.Fate.KEPT:
			has_chase = has_chase or job.is_main
		DreamRecord.Fate.RETURNED:
			if job.is_main:
				has_shoes = true
			else:
				shards += RETURN_SHARDS
	job = null
	phase = Phase.FREE
	return record


func next_night() -> void:
	night += 1
	rings = 0
	phase = Phase.FREE
	last_record = null


func fate_of(client_id: StringName) -> int:
	for record: DreamRecord in records:
		if record.client_id == client_id:
			return record.fate
	return -1


## 架子上的夢。
func kept() -> Array[DreamRecord]:
	var found: Array[DreamRecord] = []
	for record: DreamRecord in records:
		if record.fate == DreamRecord.Fate.KEPT:
			found.append(record)
	return found


func refill_board() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([night, records.size(), 7])
	while board.size() < 3:
		board.append(Commission.random_one(rng, 418 + records.size() * 3 + board.size()))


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
