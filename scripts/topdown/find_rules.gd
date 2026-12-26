class_name FindRules
extends Resource
## 夢裡的隨機事件：放幾個、放多遠、保險箱給多少、可以得到哪些強化。由 tools/make_finds.py 產生。

@export_group("放在哪裡")
## 一張地圖一定有幾個，和多一個的機率。
@export var least := 2
@export var extra_rate := 0.5
## 離起點、門幾步，彼此離幾格。
@export var far_from_ends := 8
@export var far_apart := 8.0
@export var far_from_packs := 4
## 繞路幾步以上才算不在主要路線上。
@export var detour := 6

@export_group("保險箱")
@export var safe_gear := 2
@export var safe_shards := 4
## 會燙手的多給幾個碎屑。
@export var hot_shards := 4
@export var hot_every := 2.4
@export var hot_damage := 10.0
@export var wave_size := 4
## 第一波沒打完，過幾秒也會來第二波。
@export var wave_gap := 12.0

@export_group("凍住的夢")
@export var elite_life := 3.5
@export var elite_harm := 1.3
## 打倒以後得到的，對應五種屬性。
@export var frozen: Array[RunBoon] = []

@export_group("沒有人的櫃台")
@export var deals: Array[RunBoon] = []
## 借輔助要當掉多少睡意。
@export var lend_price := 15.0
@export var lent: Array[SupportData] = []
