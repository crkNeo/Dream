extends Node
## 所有的聲音都從這裡放。聲音只是陪襯：關掉也要能玩，所以不放只有聲音才知道的事。
## 也刻意不分左右和遠近，不然閉著眼睛就聽得出王躲在哪扇門、哪個分身是真的。

const TABLE: SoundTable = preload("res://data/sounds.tres")
const FOLDER := "res://art/sound/"
const SETTINGS := "user://settings.cfg"
## 同一種聲音最多疊幾個。
const MOST := 4
const FADE := 1.6
const SILENT := -60.0
## 音量分十格。
const NOTCHES := 10
## 單發音效、環境聲和音樂各加多少。一群怪一起打的時候單發會疊起來，所以壓低。
const ONCE_GAIN := 0.0
const LOOP_GAIN := 13.0
## 同一瞬間每多一個聲音，大家各小多少分貝；最多算幾個；多快散掉（每秒幾個）。
const CROWD_STEP := 1.7
const CROWD_MOST := 6.0
const CROWD_FADE := 14.0
const BUSES: Array[StringName] = [&"Music", &"Sfx"]

## 音樂、音效各幾格。環境聲算音效。
var levels: Dictionary[StringName, int] = {&"Music": 7, &"Sfx": 7}

## 放過幾聲。介面用它看剛才那一下有沒有自己的聲音。
var count := 0

var _voices: Dictionary[StringName, AudioStreamPlayer] = {}
var _next: Dictionary[StringName, float] = {}
## 正在放的環境聲、音樂、心跳，各一個。換的時候舊的慢慢收掉。
var _now: Dictionary[StringName, StringName] = {}
var _clock := 0.0
## 現在有多擠：剛剛一起響了幾個。
var _crowd := 0.0


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus: StringName in BUSES:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	var room := AudioEffectReverb.new()
	room.room_size = 0.62
	room.damping = 0.65
	room.wet = 0.16
	room.hipass = 0.25
	AudioServer.add_bus_effect(AudioServer.get_bus_index(&"Sfx"), room)
	# 最後一道：再怎麼疊都不會破音。
	var roof := AudioEffectHardLimiter.new()
	roof.ceiling_db = -1.0
	AudioServer.add_bus_effect(0, roof)
	set_dreaming(false)


func _ready() -> void:
	var file := ConfigFile.new()
	if not _is_testing() and file.load(SETTINGS) == OK:
		for bus: StringName in BUSES:
			levels[bus] = clampi(int(file.get_value("sound", bus, levels[bus])), 0, NOTCHES)
	for bus: StringName in BUSES:
		_apply(bus)
	# 跑檢查的時候不要吵到人。錄影時沒有人在聽，但影片要有聲音。
	AudioServer.set_bus_mute(0, _is_testing() and not OS.has_feature("movie"))


## 關遊戲時還在響的先停，不然引擎會抱怨東西沒收。
func _exit_tree() -> void:
	for child: Node in get_children():
		(child as AudioStreamPlayer).stop()


func _process(delta: float) -> void:
	_clock += delta
	_crowd = maxf(_crowd - CROWD_FADE * delta, 0.0)


## 放一次。pitch 是再乘上去的高低，例如一圈比一圈低。
func play(title: StringName, pitch := 1.0) -> void:
	if not TABLE.once.has(title):
		push_error("沒有這個聲音：%s" % title)
		return
	var row := TABLE.once[title]
	if _clock < _next.get(title, 0.0):
		return
	_next[title] = _clock + row.z
	var voice := _voice_of(title, row)
	voice.pitch_scale = pitch
	voice.volume_db = row.x + ONCE_GAIN - CROWD_STEP * _crowd
	_crowd = minf(_crowd + 1.0, CROWD_MOST)
	voice.play()
	count += 1


## 還在響的馬上停，例如把電話按掉。
func hush(title: StringName) -> void:
	if _voices.has(title):
		_voices[title].stop()


## 這個地方的環境聲和音樂，空的就是安靜。王停下來的時候只剩心跳。
func scene(air: StringName, tune: StringName, has_heart := false) -> void:
	_change(&"heart", &"heart" if has_heart else &"")
	_change(&"air", air)
	_change(&"song", tune)


## 夢裡有一點回音，鋪子裡沒有。
func set_dreaming(value: bool) -> void:
	AudioServer.set_bus_effect_enabled(AudioServer.get_bus_index(&"Sfx"), 0, value)


## 現在放的是什麼，檢查用。
func now(kind: StringName) -> StringName:
	return _now.get(kind, &"")


## 調一格，馬上聽得到，也馬上記住。
func turn(bus: StringName, step: int) -> void:
	levels[bus] = clampi(levels[bus] + step, 0, NOTCHES)
	_apply(bus)
	play(&"ui_ok")
	if _is_testing():
		return
	var file := ConfigFile.new()
	for each: StringName in BUSES:
		file.set_value("sound", each, levels[each])
	file.save(SETTINGS)


func _apply(bus: StringName) -> void:
	var index := AudioServer.get_bus_index(bus)
	AudioServer.set_bus_mute(index, levels[bus] == 0)
	# 平方：每一格聽起來差不多大。
	AudioServer.set_bus_volume_db(index, linear_to_db(pow(levels[bus] / 7.0, 2.0) + 0.0001))


## 檢查不能蓋掉玩家調好的音量。
func _is_testing() -> bool:
	return Story.save_path == ""


func _voice_of(title: StringName, row: Vector4) -> AudioStreamPlayer:
	if _voices.has(title):
		return _voices[title]
	var mixed := AudioStreamRandomizer.new()
	mixed.random_pitch = 1.0 + row.y
	for index: int in int(row.w):
		mixed.add_stream(-1, load(FOLDER + "%s_%d.ogg" % [title, index + 1]) as AudioStream)
	var voice := AudioStreamPlayer.new()
	voice.stream = mixed
	voice.max_polyphony = MOST
	voice.bus = &"Sfx"
	add_child(voice)
	_voices[title] = voice
	return voice


func _change(kind: StringName, title: StringName) -> void:
	if now(kind) == title:
		return
	var old := get_node_or_null(NodePath(kind)) as AudioStreamPlayer
	if old != null:
		# 名字讓給新的，自己慢慢變小聲再離開。
		old.name = "leaving"
		var away := old.create_tween()
		away.tween_property(old, "volume_db", SILENT, FADE)
		away.tween_callback(old.queue_free)
	_now[kind] = title
	if title == &"":
		return
	var row := TABLE.loops[title]
	var stream := load(FOLDER + "%s.ogg" % title) as AudioStreamOggVorbis
	stream.loop = true
	stream.loop_offset = row.y
	var fresh := AudioStreamPlayer.new()
	fresh.name = kind
	fresh.stream = stream
	fresh.bus = &"Music" if kind == &"song" else &"Sfx"
	fresh.volume_db = SILENT
	add_child(fresh)
	fresh.play()
	fresh.create_tween().tween_property(fresh, "volume_db", row.x + LOOP_GAIN, FADE * 0.6) \
		.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_EXPO)
