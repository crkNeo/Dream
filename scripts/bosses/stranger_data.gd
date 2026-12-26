class_name StrangerData
extends BossData
## Theo 夢裡「認不得的人」的數值。張傘橫掃沿用「橫掃」那組，破綻要自己認出來。

@export_group("認錯人")
## 圍成一圈的人數，半血後多一個。
@export var doubles_count := 3
## 繞著圈走多久才出手，這段時間可以去打真的那個。
@export var doubles_time := 2.8
@export var doubles_windup := 1.05
@export var doubles_damage := 16.0
## 沒認出來的話，過多久再來一次。
@export var doubles_again := 6.0
## 打到假的，便條多久後爆開。
@export var wrong_windup := 0.85
@export var wrong_damage := 12.0

@export_group("便條")
@export var note_count := 5
@export var note_every := 0.42
@export var note_windup := 1.0
@export var note_reach := 42.0
@export var note_damage := 13.0

@export_group("借傘")
@export var throw_damage := 16.0
@export var throw_windup := 0.8
@export var back_windup := 0.7


func make() -> TdBoss:
	return TdBossStranger.new()
