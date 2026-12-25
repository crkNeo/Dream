class_name GearRules
extends Resource
## 裝備的底材、詞綴和掉落機率。由 tools/make_gear.py 產生。

@export var bag_size := 24
## 第幾階的單子最高掉到第幾階的詞綴，之後都用 last_tier。
@export var tier_caps: Array[int] = []
@export var last_tier := 5
## 一般敵人掉裝備的機率，和其中有多少是沒有詞綴的。
@export var enemy_chance := 0.1
@export var plain_share := 0.4
## 守門的掉稀有的機率，不然就是特別。
@export var guard_rare := 0.5
## 這個夢自己那種碎屑佔幾成。
@export var own_shard := 0.5
@export var bases: Array[GearBase] = []
@export var affixes: Array[AffixData] = []


func tier_cap(tier: int) -> int:
	return tier_caps[tier - 1] if tier <= tier_caps.size() else last_tier
