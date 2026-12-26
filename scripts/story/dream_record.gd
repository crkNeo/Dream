class_name DreamRecord
extends RefCounted
## 處理過的一個夢：誰的、怎麼處理、哪一晚。

## SCATTERED：收押之後又打散了。
enum Fate { CLEARED, KEPT, RETURNED, SCATTERED }

var client := ""
var client_id := &""
var dream := ""
var is_main := false
var fate := Fate.CLEARED
var night := 1
## 收押的夢裡是哪一顆輔助。
var gift := &""
## 那顆輔助接在哪一招，空的就是沒接。
var linked := &""
## 觸發輔助要放出來的那一招。
var aims := &""
## 收押的夢放在庫房，不在架上。
var stored := false
## 歸還會換到幾個碎屑，照那張單子的階級和詞綴。
var worth := Story.RETURN_SHARDS
## 烙印後才還，東西沒有換成他送的那種。
var is_left := false
## 和王打了幾秒，寫在傳奇上。
var fought := 0
## 歸還時選了哪一種碎屑，結算那一次用，不存檔。
var picked := &""
## 拿到多少錢或碎屑，結算那一次用，不存檔。
var earned := 0
## 這張做完，牆上開始出現第幾階的單子。沒有就是 0。
var opened := 0
## 這張拿到幾點天賦，結算那一次用，不存檔。
var points := 0


## 押了幾晚。滿三晚就烙印。
func nights_held(now: int) -> int:
	return now - night if fate == Fate.KEPT else 0
