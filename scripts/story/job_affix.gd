class_name JobAffix
extends Resource
## 一條委託詞綴：夢變難的方式，和多給的報酬。

@export var id := &""
@export var title := ""
@export var harder := ""
@export var better := ""
## 影響的數值，在 Commission.total() 加總。
@export var stats: Dictionary[StringName, float] = {}
