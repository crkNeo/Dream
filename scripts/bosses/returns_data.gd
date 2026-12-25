class_name ReturnsData
extends BossData
## Paul 夢裡「來退貨的人」的數值。從門衝出來沿用「追趕」那組，關門震開沿用「橫掃」。

@export_group("敲門")
## 進門之後，敲多久才開門衝出來。
@export var knock_time := 0.4
@export var door_run := 380.0
## 撞上退貨箱會愣住多久，這是反擊的機會。
@export var crash_time := 1.1

@export_group("退貨箱")
@export var box_damage := 14.0
@export var box_reach := 38.0
@export var box_count := 3
@export var box_windup := 0.95
## 場上最多幾箱，再多就壞掉最舊的。
@export var box_most := 4

@export_group("所有的門（半血後）")
@export var doors_damage := 18.0
@export var doors_waves := 2
@export var doors_windup := 1.4


func make() -> TdBoss:
	return TdBossReturns.new()
