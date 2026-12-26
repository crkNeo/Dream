class_name Commission
extends RefCounted
## 一張委託：誰的夢、什麼夢、從哪張地圖開始。

## 在王面前選了哪一邊。NONE 是沒有停下來過，回鋪子才三選一。
enum Verdict { NONE, STRUCK, SPARED }

const RULES := preload("res://data/jobs.tres")
## 主線照順序，第幾位就是第幾晚、第幾階：名字、夢、當票上的話、地圖種子。
const PLANS: Dictionary[StringName, Array] = {
	&"ines": ["Ines", "被追卻跑不動", "有人提著燈走過來。我跑不動。", 11],
	&"paul": ["Paul", "燈一直暗下去", "我說很亮。門一開就暗了。", 23],
	&"theo": ["Theo", "叫不出名字的家", "我回到家。大家都很客氣，問我找誰。", 39],
	&"grace": ["Grace", "當眾沒穿衣服", "我念名單。大家都轉過來看我。", 57],
	&"walt": ["Walt", "以為醒了", "末班車開完了，怎麼又發車。", 71],
	&"mara": ["Mara", "收在罐子裡的花", "我包了一束。不知道要給誰。", 86],
	&"oscar": ["Oscar", "開獎之前就知道", "號碼寫在牆上，每一面都一樣。", 97],
	&"lena": ["Lena", "一直往下掉", "快摸到燈的時候，就掉下去。", 108],
	&"former": ["前任掌櫃", "以為還很遠", "遠處有一點光。我開得很慢。", 119],
	&"brother": ["最後一位客人", "一直走不到", "有個人提著燈，走不到我家。", 1],
}
## 主線的客人：收押學會哪一招、歸還拿到哪件傳奇、夢在哪張地圖、押的是哪樣東西、夢的屬性。
const MAINS: Dictionary[StringName, Array] = {
	&"ines": [&"chase", &"night_shoes", &"hospital", "紅鞋", &"fear"],
	# 傳奇的 id 是存檔用的，手電筒原本叫乳牙，改名不改 id。燈泡散射也一樣，id 還是 teeth。
	&"paul": [&"teeth", &"milk_tooth", &"doors", "手電筒", &"fear"],
	&"theo": [&"whisper", &"umbrella", &"notes", "黃傘", &"desire"],
	&"grace": [&"alarm", &"coat", &"office", "外套", &"desire"],
	&"walt": [&"bus", &"uncut", &"bus", "車票", &"repeat"],
	# 沒有技能或傳奇的就是空的。
	&"mara": [&"", &"lavender", &"flower", "薰衣草", &"desire"],
	&"oscar": [&"draw", &"slip", &"lotto", "彩券", &"repeat"],
	&"lena": [&"crash", &"spare_bulb", &"poles", "燈泡", &"fear"],
	&"former": [&"", &"", &"road", "提燈", &"wake"],
	&"brother": [&"", &"", &"home", "手機", &"wake"],
}
## 地圖：data/dreams/ 的資料夾，和寫給玩家看的名字。
const PLACES: Dictionary[StringName, String] = {
	&"chased": "深夜街區", &"hospital": "走不到底的夜班", &"doors": "敲不完的門",
	&"notes": "貼滿便條的家", &"office": "沒有牆的辦公室", &"bus": "開不完的末班車",
	&"flower": "花開得太滿的店", &"lotto": "還沒開獎的彩券行", &"poles": "沒有頂的電線桿",
	&"road": "沒有燈的那條路", &"home": "回家的路",
}
## 不用簽當票的：Mara 是來拿回東西的，最後一位客人不是來當夢的。
const NO_TICKET: Array[StringName] = [&"mara", &"brother"]
## 熟客會再來，夢押久了會烙印。
const REGULARS: Array[StringName] = [&"ines", &"theo", &"walt"]

var client := ""
var client_id := &""
var dream := ""
## 客人自己寫在單子上的一句話。
var note := ""
## 主線單會推進到下一晚，隨機單不會。
var is_main := false
## 夢在哪張地圖。
var place := &"chased"
var map_seed := 1
var number := 1
## 這張單已經撿過多少碎屑，重打時不會再給一次。
var taken := 0
## 和王打了幾秒。
var fought := 0
## 這張單撿過哪些裝備。
var looted: Array = []
## Verdict 的哪一個。
var verdict := 0
## 第十晚的路和按住都走過了。打輸重來時直接到王面前，不用存檔。
var is_home := false
## 沒剪過的車票在這張單用掉了。
var is_punched := false
## 收押的話，抽得出哪一顆輔助。主線的夢是空的。
var gift := &""
## 難度。敵人和掉的裝備都看它。
var tier := 1
## 委託詞綴的名稱。
var affixes: Array = []


static func main(who: StringName) -> Commission:
	var plan: Array = PLANS[who]
	var job := Commission.new()
	job.client = plan[0]
	job.client_id = who
	job.dream = plan[1]
	job.note = plan[2]
	job.is_main = true
	job.place = MAINS[who][2]
	job.map_seed = plan[3]
	job.tier = PLANS.keys().find(who) + 1
	job.number = 416 + job.tier
	return job


## 今晚還沒處理的主線。沒有就是空的。
static func due() -> Commission:
	if Story.night > PLANS.size():
		return null
	var who: StringName = PLANS.keys()[Story.night - 1]
	return main(who) if Story.fate_of(who) < 0 else null


static func skill_of(who: StringName) -> StringName:
	return MAINS[who][0] if MAINS.has(who) else &""


static func legend_of(who: StringName) -> StringName:
	return MAINS[who][1] if MAINS.has(who) else &""


static func thing_of(who: StringName) -> String:
	return MAINS[who][3] if MAINS.has(who) else ""


## 散客目前都夢到「被追卻跑不動」，是恐懼。
static func shard_of(who: StringName) -> StringName:
	return MAINS[who][4] if MAINS.has(who) else &"fear"


## 散客會夢到哪些地方：街區一開始就有，主線客人的夢處理完，他的地圖才加進來。
static func open_places() -> Array[StringName]:
	var found: Array[StringName] = [&"chased"]
	for who: StringName in MAINS:
		if Story.fate_of(who) >= 0:
			found.append(MAINS[who][2])
	return found


## 隨機單：同一個夢，不同的人、不同的地方。
static func random_one(rng: RandomNumberGenerator, number: int, tier: int = 1) -> Commission:
	var people: Array[Array] = [
		["送報的人", "後面有腳踏車的聲音。我不敢回頭。"],
		["考生", "鐘響了，我還在路上。"],
		["搬家工人", "箱子越來越重，路越來越長。"],
		["保險業務", "我的鞋黏在地上。"],
		["遛狗的人", "狗早就跑掉了，繩子還在拉。"],
		["不肯留名", "別問。拿走就好。"],
	]
	var who: Array = people[rng.randi() % people.size()]
	var job := Commission.new()
	job.client = who[0]
	job.dream = "被追卻跑不動"
	job.note = who[1]
	job.map_seed = rng.randi_range(100, 99999)
	job.number = number
	job.tier = tier
	for index: int in rng.randi_range(RULES.fewest[tier - 1], RULES.most[tier - 1]):
		job.add_affix(rng)
	var open := open_places()
	job.place = open[rng.randi() % open.size()]
	return job


## 牆上該有哪幾階：最高的一定有一張，其他低一到兩階。
static func next_tier(rng: RandomNumberGenerator, board: Array[Commission], top: int) -> int:
	if board.all(func(job: Commission) -> bool: return job.tier < top):
		return top
	return maxi(top - rng.randi_range(1, 2), 1)


## 變深的時候，詞綴補到那一階最少的條數。沒變深就不動，用碎屑拿掉的才不會長回來。
func deepen(to: int, rng: RandomNumberGenerator) -> void:
	if to <= tier:
		return
	tier = to
	while affixes.size() < RULES.fewest[tier - 1]:
		add_affix(rng)


## 存檔裡看不懂的詞綴和地圖丟掉，階級拉回範圍內。
func tidy() -> void:
	if MAINS.has(client_id):
		# 舊存檔的主線還在街區。換了地圖，在那邊撿過的就不算。
		if place != MAINS[client_id][2]:
			looted.clear()
			taken = 0
		place = MAINS[client_id][2]
	elif not PLACES.has(place):
		place = &"chased"
	tier = clampi(tier, 1, RULES.most_tier)
	var known: Array = []
	for entry: Variant in affixes:
		var id := StringName(str(entry))
		if RULES.find(id) != null and id not in known:
			known.append(id)
	affixes = known


func marks() -> Array[JobAffix]:
	var found: Array[JobAffix] = []
	for id: StringName in affixes:
		found.append(RULES.find(id))
	return found


func total(stat: StringName) -> float:
	var sum := 0.0
	for affix: JobAffix in marks():
		sum += affix.stats.get(stat, 0.0)
	return sum


## 敵人的體力是幾倍。
func life() -> float:
	return pow(RULES.life_step, tier - 1) * (1.0 + total(&"life"))


## 敵人打人是幾倍痛。
func harm() -> float:
	return pow(RULES.harm_step, tier - 1)


func pay() -> int:
	var base := Story.MAIN_PAY if is_main else Story.RANDOM_PAY
	return roundi(base * _deeper() * (1.0 + total(&"pay")))


## 歸還時給幾個碎屑。
func returned() -> int:
	return roundi(Story.RETURN_SHARDS * _deeper() * (1.0 + total(&"shards")))


func _deeper() -> float:
	return 1.0 + RULES.pay_step * (tier - 1)


# ---- 用碎屑改單子 ----


func add_affix(rng: RandomNumberGenerator) -> void:
	var pool := RULES.affixes.filter(func(affix: JobAffix) -> bool: return affix.id not in affixes)
	affixes.append(pool[rng.randi() % pool.size()].id)


## 不能用的理由，空的就是可以。
func refusal(kind: StringName) -> String:
	if Story.bits.get(kind, 0) <= 0:
		return "沒有%s碎屑" % Gear.SHARD_NAMES[kind]
	if kind == &"desire":
		return "詞綴滿 %d 條了" % RULES.affix_limit if affixes.size() >= RULES.affix_limit else ""
	return "沒有詞綴" if affixes.is_empty() else ""


## 恐懼重洗全部、慾望加一條、重複換掉一條、清醒拿掉一條。
func craft(kind: StringName) -> String:
	var reason := refusal(kind)
	if reason != "":
		return reason
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	match kind:
		&"fear":
			var count := affixes.size()
			affixes.clear()
			for index: int in count:
				add_affix(rng)
		&"desire":
			add_affix(rng)
		&"repeat":
			# 先加再拿掉舊的，才不會換到同一條。
			add_affix(rng)
			affixes.remove_at(rng.randi() % (affixes.size() - 1))
		&"wake":
			affixes.remove_at(rng.randi() % affixes.size())
	Story.bits[kind] -= 1
	Story.save()
	return ""
