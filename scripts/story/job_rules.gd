class_name JobRules
extends Resource
## 委託單的階級和詞綴。打開 data/jobs.tres 就能調。

@export var most_tier := 10
## 每高一階，敵人的體力和傷害乘多少。
@export var life_step := 1.35
@export var harm_step := 1.18
## 每高一階，錢和歸還的碎屑多幾成。
@export var pay_step := 0.15
## 打散拿到的碎屑，是歸還的幾倍。
@export var scatter_more := 2.0
## 每一階的單子最少、最多有幾條詞綴。
@export var fewest: Array[int] = []
@export var most: Array[int] = []
## 用碎屑最多加到幾條。
@export var affix_limit := 4
## 超時之後敵人的傷害變幾倍。
@export var late_harm := 1.5
@export var affixes: Array[JobAffix] = []
## 第幾晚起，留在鋪子裡的東西可以拿下來穿。
@export var legend_night := 9


func find(id: StringName) -> JobAffix:
	for affix: JobAffix in affixes:
		if affix.id == id:
			return affix
	return null
