class_name SaveFile
extends RefCounted
## 存檔的讀寫。先寫到旁邊再換名字，留一份上一次的，寫到一半斷電也不會整個不見。
## 用 JSON，不用 Godot 自己的格式，因為讀別人給的存檔時不能執行到裡面的程式。

enum Found { NOTHING, LOADED, TOO_NEW }

const VERSION := 1


## 寫不進去就保留舊的，回傳假。
static func write(path: String, data: Dictionary) -> bool:
	data["version"] = VERSION
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(data, "\t"))
		file.close()
	if _parse(path + ".tmp").is_empty():
		push_warning("存檔寫不進去：%s" % path)
		return false
	return _promote(path)


## 由新到舊找一份能用的。壞掉的改名留著，不蓋掉。
## 比這版遊戲還新的不硬讀也不改名，更新遊戲之後才接得回來。
static func read(path: String, is_good: Callable) -> Found:
	for option: String in _copies(path):
		var data := _parse(option)
		if data.get("version", 0.0) > VERSION:
			return Found.TOO_NEW
		if not data.is_empty() and is_good.call(data):
			if option == path + ".tmp":
				# 上次寫完還沒換名字就關掉了，現在補做。
				_promote(path)
			return Found.LOADED
		push_warning("存檔讀不出來，先改名留著：%s" % option)
		DirAccess.rename_absolute(option, "%s.broken-%s" % [option, _stamp()])
	return Found.NOTHING


## 重新開始時，把最新的進度收到旁邊。檔名有時間，重來幾次都不會互相蓋掉。
static func shelve(path: String) -> void:
	var copies := _copies(path)
	for index: int in copies.size():
		if index == 0:
			DirAccess.rename_absolute(copies[0], "%s.old-%s" % [path, _stamp()])
		else:
			DirAccess.remove_absolute(copies[index])


## 把物件裡指定的欄位抄成字典。
static func pack(thing: Object, names: Array[StringName]) -> Dictionary:
	var data := {}
	for title: StringName in names:
		data[title] = thing.get(title)
	return data


## 抄回去，型別不對就回傳假。舊存檔沒有的欄位維持原本的值。
static func unpack(thing: Object, names: Array[StringName], data: Dictionary) -> bool:
	for title: StringName in names:
		if not data.has(title):
			continue
		var wanted := typeof(thing.get(title))
		var given := typeof(data[title])
		# JSON 只有小數和字串，整數和名稱讀進來會自己轉。
		var is_near := wanted == TYPE_INT and given == TYPE_FLOAT
		is_near = is_near or (wanted == TYPE_STRING_NAME and given == TYPE_STRING)
		if given != wanted and not is_near:
			return false
		thing.set(title, data[title])
	return true


## 現有的檔案，由新到舊。還留著的 .tmp 一定是最新的，不然就是沒寫完。
static func _copies(path: String) -> Array[String]:
	var found: Array[String] = []
	for tail: String in [".tmp", "", ".bak"]:
		if FileAccess.file_exists(path + tail):
			found.append(path + tail)
	return found


static func _promote(path: String) -> bool:
	if FileAccess.file_exists(path):
		DirAccess.rename_absolute(path, path + ".bak")
	return DirAccess.rename_absolute(path + ".tmp", path) == OK


static func _stamp() -> String:
	var now := Time.get_datetime_string_from_system().replace(":", "")
	return "%s-%d" % [now, Time.get_ticks_msec()]


static func _parse(path: String) -> Dictionary:
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		return {}
	var data := json.data as Dictionary
	return data if data.get("version") is float else {}
