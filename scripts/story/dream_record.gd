class_name DreamRecord
extends RefCounted
## 處理過的一個夢：誰的、怎麼處理、哪一晚。

enum Fate { CLEARED, KEPT, RETURNED }

var client := ""
var client_id := &""
var dream := ""
var is_main := false
var fate := Fate.CLEARED
var night := 1


## 押了幾晚。滿三晚就烙印。
func nights_held(now: int) -> int:
	return now - night if fate == Fate.KEPT else 0
