class_name Commission
extends RefCounted
## 一張委託：誰的夢、什麼夢、從哪張地圖開始。

var client := ""
var client_id := &""
var dream := ""
## 客人自己寫在單子上的一句話。
var note := ""
## 主線單會推進到下一晚，隨機單不會。
var is_main := false
var map_seed := 1
var number := 1
## 這張單已經撿過多少碎屑，重打時不會再給一次。
var taken := 0


static func ines() -> Commission:
	var job := Commission.new()
	job.client = "Ines"
	job.client_id = &"ines"
	job.dream = "被追卻跑不動"
	job.note = "有人在走廊盡頭等我。我一直到不了。"
	job.is_main = true
	job.map_seed = 11
	job.number = 417
	return job


## 隨機單：同一個夢，不同的人。
static func random_one(rng: RandomNumberGenerator, number: int) -> Commission:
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
	return job
