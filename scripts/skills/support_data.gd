class_name SupportData
extends Resource
## 一顆輔助：接在招式上，改變那招怎麼打。收押散客的夢會拿到。

## 存檔用，定了就不要改。
@export var id := &""
@export var title := ""
## 三選一卡片上的一句話。
@export var brief := ""
@export var summary := ""
@export var tint := Color.WHITE
## 觸發輔助的條件，對應 Trigger 裡的名字。空的就是一般輔助。
@export var trigger := &""

@export_group("數值")
## 接上之後，這招的威力乘多少。
@export var power := 1.0
## 自動再放幾次。
@export var extra_casts := 0
## 每次命中多疊 1 層恐慌，照這一下的幾成傷害算。
@export var fear := 0.0
## 每造成 100% 武器傷害，累積多少著迷。
@export var charm := 0.0
## 倒下的敵人炸開，傷害是他體力上限的幾成。
@export var burst := 0.0
## 炸多大，單位是格。
@export var burst_radius := 2.0
## 打中之後多久內倒下，還算這招打倒的。
@export var burst_time := 4.0
