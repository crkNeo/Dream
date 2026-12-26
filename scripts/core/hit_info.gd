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
## 倒戈多久，加在原本的時間上。
var charm_extra := 0.0
## 從四面八方來的，像腳下的圓圈，沒有正面背面。
var is_around := false
## 恐慌傷害乘多少。
var panic_power := 1.0
## 恐慌多幾秒。
var panic_extra := 0.0
## 算傷害時的「增加」總和，之後要再加的才能相加。
var increased := 0.0
## 多疊 1 層恐慌，照這一下的幾成傷害算。
var fear := 0.0
## 倒下時要炸開的話，是哪一顆輔助。
var burst: SupportData
## 這一招接的觸發輔助，沒有就是空的。
var trigger: Trigger
## 這一下是被觸發出來的話，是哪一招放的。
var cast_by: Skill
## 看起來是哪一招打的，特效用。不影響傷害。
var look := &"lantern"
