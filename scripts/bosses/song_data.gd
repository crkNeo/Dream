class_name SongData
extends BossData
## 第六晚以後的王。每一招是一串照拍子落下的預告，數值都在 numbers，名稱是「招式_數值」。

## 用哪一隻王的程式：td_boss_名字.gd。
@export var king := &"hands"
@export var numbers: Dictionary[StringName, float] = {}
## 身體多寬、多高，鏡頭和擋路用。
@export var wide := 20.0
@export var high := 112.0


func make() -> TdBoss:
	# 用到才載入：王的程式也會讀這份數值，互相 preload 會繞圈。
	return (load("res://scripts/topdown/td_boss_%s.gd" % king) as GDScript).new() as TdBoss
