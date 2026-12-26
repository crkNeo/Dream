class_name CoatData
extends BossData
## 開場由玩家操作的那件大衣。招式比平常快很多，因為這次是你在出手。

@export_group("由你操作")
@export var walk_speed := 128.0
@export var swing_rest := 0.22
@export var stomp_far := 150.0
@export var stomp_rest := 0.2
@export var rush_reach := 230.0
@export var rush_rest := 0.18

@export_group("提燈的人")
## 每一次走回來的反應時間、體力、力道。回來越多次越會打。
@export var reactions: Array[float] = [0.36, 0.27, 0.21, 0.17]
@export var lives: Array[float] = [80.0, 130.0, 210.0, 320.0]
@export var weapons: Array[float] = [17.0, 24.0, 34.0, 48.0]
## 打超過這麼久，他的力道開始往上加，開場才不會拖太長。
@export var patience := 62.0

@export_group("按住")
## 前幾秒放不開手，最多撐幾秒。
@export var hold_least := 10.0
@export var hold_most := 28.0


func make() -> TdBoss:
	return TdBossCoat.new()
