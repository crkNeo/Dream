class_name SoundCheck
extends RefCounted
## 聲音：每個名字都有檔案、每張地圖有自己的環境聲、換場換得對、音量調得動，而且聽不出王在哪裡。

const RunnerScript := preload("res://tests/topdown_runner.gd")

var run: RunnerScript
var room: TdRoom


func _init(host: RunnerScript) -> void:
	run = host
	room = host._room


func all() -> void:
	_check_files()
	_check_names()
	_check_scenes()
	_check_crowd()
	_check_volume()
	room.dream_index = 0
	run._reset()


func _check_files() -> void:
	var missing: Array[String] = []
	for title: StringName in Sounds.TABLE.once:
		for index: int in int(Sounds.TABLE.once[title].w):
			missing.append("%s_%d" % [title, index + 1])
	for title: StringName in Sounds.TABLE.loops:
		missing.append(String(title))
	var total := missing.size()
	missing = missing.filter(
		func(title: String) -> bool:
			return not ResourceLoader.exists(Sounds.FOLDER + title + ".ogg")
	)
	run._check("每個聲音都有檔案", missing.is_empty() and total > 100, "%d 個檔" % total)


## 程式裡寫到的名字，表裡都要有。打錯字只會變成沒聲音，很難發現。
func _check_names() -> void:
	var used: Array[StringName] = []
	used.append_array(TdStepEffects.VOICES.values())
	used.append_array(TdStepEffects.SHAPES.values())
	used.append_array(TdCastEffects.GOT)
	var call_of := RegEx.create_from_string("Sounds\\.(?:play|hush)[^\\n]*")
	var name_of := RegEx.create_from_string("&\"(\\w+)\"")
	for folder: String in ["core", "shop", "story", "topdown", "skills"]:
		for file: String in DirAccess.get_files_at("res://scripts/" + folder):
			if not file.ends_with(".gd"):
				continue
			var text := FileAccess.get_file_as_string("res://scripts/%s/%s" % [folder, file])
			for line: RegExMatch in call_of.search_all(text):
				for found: RegExMatch in name_of.search_all(line.get_string()):
					used.append(StringName(found.get_string(1)))
	var wrong := used.filter(
		func(title: StringName) -> bool: return not Sounds.TABLE.once.has(title)
	)
	run._check("程式裡放的每個聲音都在表裡", wrong.is_empty() and used.size() > 60, str(wrong))


func _check_scenes() -> void:
	var is_right := true
	for index: int in room.places.size():
		room.dream_index = index
		is_right = is_right and Sounds.TABLE.loops.has(TdMusic.air_of(room.theme_now()))
	run._check("每張地圖都有環境聲", is_right)
	room.dream_index = 0
	room.build_now(1)
	TdMusic.follow(room)
	var walking := Sounds.now(&"song")
	room.build_arena(1)
	TdMusic.follow(room)
	var fighting := Sounds.now(&"song")
	room.boss.has_stopped = true
	TdMusic.follow(room)
	is_right = walking == &"song_dream" and fighting == &"song_king"
	is_right = is_right and Sounds.now(&"song") == &"" and Sounds.now(&"air") != &""
	run._check("走路、打王、王停下來，音樂各不相同", is_right, "%s、%s" % [walking, fighting])


func _check_crowd() -> void:
	Sounds._crowd = 0.0
	Sounds._next.clear()
	Sounds.play(&"hit")
	var alone: float = Sounds._voices[&"hit"].volume_db
	for title: StringName in [&"swing", &"crit", &"vanish"]:
		Sounds.play(title)
	Sounds._next.clear()
	Sounds.play(&"hit")
	var together: float = Sounds._voices[&"hit"].volume_db
	run._check("一起響的越多，每一聲越小", together < alone - 4.0, "%.1f → %.1f" % [alone, together])
	var is_flat := Sounds.get_children().all(
		func(node: Node) -> bool: return node is AudioStreamPlayer
	)
	run._check("聲音不分左右遠近，聽不出王躲在哪裡", is_flat)


func _check_volume() -> void:
	var before := Sounds.levels.duplicate()
	var stamp := FileAccess.get_modified_time(Sounds.SETTINGS)
	var rows := VolumeRows.new()
	rows._box = Rect2(180, 150, 280, 50)
	Sounds.levels[&"Music"] = 9
	var key := InputEventKey.new()
	key.physical_keycode = KEY_D
	key.keycode = KEY_D
	key.pressed = true
	for index: int in 3:
		rows.handle(key)
	var is_right: bool = Sounds.levels[&"Music"] == Sounds.NOTCHES
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = rows._line(1).position + Vector2(VolumeRows.STEP * 2.5, 8)
	rows.handle(click)
	is_right = is_right and Sounds.levels[&"Sfx"] == 3 and rows.index == 1
	click.position = rows._line(1).position + Vector2(-2, 8)
	rows.handle(click)
	is_right = is_right and AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Sfx"))
	# 左搖桿推著不放只算一次。
	for stick: Vector2 in [Vector2.ZERO, Vector2(0.1, -1.0), Vector2(0.1, -1.0)]:
		rows.push(stick)
	is_right = is_right and rows.index == 0
	run._check("音量用按鍵、滑鼠和搖桿都調得動，最小是靜音", is_right)
	is_right = FileAccess.get_modified_time(Sounds.SETTINGS) == stamp
	for bus: StringName in Sounds.BUSES:
		Sounds.levels[bus] = before[bus]
		Sounds._apply(bus)
	run._check("檢查不會改到玩家調好的音量", is_right)
