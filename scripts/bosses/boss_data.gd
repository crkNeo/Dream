class_name BossData
extends Resource
## 一隻王的數值。打開 data/bosses/ 裡的檔案就能調難度。

@export var title := ""
@export var max_health := 5000.0
@export var move_speed := 74.0
## 潛行、追趕時身體淡掉多少，1 是完全看不見。關掉聲音也要找得到牠，所以不能太高。
@export_range(0.0, 1.0) var fade := 0.5
## 血條旁邊掛的東西：那位客人抵押的，是裝備圖示的第幾格。
@export var emblem := 6

@export_group("破綻")
## 每隔幾秒露出一次破綻。
@export var weak_every := 12.0
@export var weak_time := 2.0
## 破綻時受到的傷害變成幾倍。
@export var weak_power := 1.5
## 露出破綻時畫面上的提示。
@export var weak_line := "踩到鞋帶了，快打！"
## 半血後喊的那句。
@export var rage_line := "鞋印變多了"

@export_group("踩踏")
@export var stomp_damage := 16.0
@export var stomp_radius := 50.0
@export var stomp_count := 3
## 第一腳的預告，後面幾腳會快一點。
@export var stomp_windup := 0.85

@export_group("橫掃")
@export var sweep_damage := 20.0
@export var sweep_reach := 122.0
@export_range(10.0, 180.0) var sweep_half_angle := 75.0
@export var sweep_windup := 0.8
@export var sweep_push := 300.0

@export_group("追趕")
@export var chase_damage := 18.0
@export var chase_count := 3
@export var chase_speed := 520.0
@export var chase_windup := 0.65

@export_group("四面腳步（半血後）")
@export var crowd_damage := 14.0
@export var crowd_radius := 44.0
@export var crowd_waves := 4
@export var crowd_windup := 0.95


## 這份數值給哪一隻王用。招式不一樣的王，各自有一份繼承這裡的數值檔。
func make() -> TdBoss:
	return TdBoss.new()
