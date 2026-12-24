class_name HitInfo
extends RefCounted
## 一次命中的資料。

var amount := 0.0
var is_crit := false
## 擊退方向：1 向右，-1 向左。
var direction := 1.0
var knockback := 0.0
## 為真時打斷對方的動作。
var staggers := false
## 疊幾層恐慌。
var panic := 0
## 被護盾擋掉多少。
var blocked := 0.0
## 累積多少著迷。
var charm := 0.0
