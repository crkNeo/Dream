class_name RosterData
extends BossData
## Grace 夢裡「念名單的人」的數值。

@export_group("念號碼")
@export var read_damage := 15.0
@export var read_reach := 58.0
## 第一個號碼的預告，之後每個號碼晚多久。
@export var read_windup := 1.15
@export var read_every := 0.45
## 兩個名字一起念的時候，每一組晚多久。
@export var pair_every := 0.75

@export_group("名單鞭")
@export var whip_damage := 14.0
@export var whip_reach := 250.0
@export var whip_windup := 0.8

@export_group("所有人轉頭")
@export var stare_damage := 24.0
@export var stare_reach := 330.0
@export var stare_windup := 2.1


func make() -> TdBoss:
	return TdBossRoster.new()
