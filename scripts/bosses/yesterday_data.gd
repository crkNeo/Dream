class_name YesterdayData
extends BossData
## Walt 夢裡「昨天的自己」的數值。

@export_group("重做一遍")
## 重做主角剛才幾秒的動作。
@export var echo_time := 3.0
## 重做得比本人快多少。
@export var echo_pace := 1.25
@export var echo_damage := 15.0
@export var echo_reach := 70.0
@export_range(10.0, 180.0) var echo_half_angle := 65.0
## 站到起點、還沒開始動的時間。
@export var echo_wait := 0.75
## 一次最多重做幾下出手，兩下之間至少隔多久。
@export var echo_strikes := 3
@export var echo_gap := 0.45

@export_group("公車")
@export var bus_damage := 20.0
@export var bus_half_width := 30.0
@export var bus_windup := 1.05
@export var bus_count := 2

@export_group("按鈴")
## 所有人回到幾秒前站的地方。
@export var bell_back := 3.0
@export var bell_wait := 1.1
## 倒退之後，腳下那一圈多久才砸下來。
@export var bell_after := 0.8
@export var bell_damage := 18.0
@export var bell_reach := 58.0


func make() -> TdBoss:
	return TdBossYesterday.new()
