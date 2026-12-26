class_name TdMusic
## 夢裡現在該放什麼：每張地圖自己的環境聲，走路、打王、王停下來各不一樣。

## 沒有自己環境聲的舊地圖，借哪一張的。
const BORROW: Dictionary[StringName, StringName] = {
	&"awake": &"air_hospital", &"chased": &"air_doors", &"falling": &"air_poles",
	&"party": &"air_lotto", &"tomorrow": &"air_road",
}
## 室外：腳步踩在土和草上，走路的音樂也暗一點。
const OUTDOORS: Array[StringName] = [&"air_flower", &"air_poles", &"air_road"]


## 每次更新都叫也沒關係，同一首不會重來。
static func follow(room: TdRoom) -> void:
	if room == null or room.is_building or room.theme == null:
		return
	Sounds.set_dreaming(true)
	var air := air_of(room.theme)
	var is_calm := room.story != null and room.story.is_deciding()
	var tune := &"song_dark" if air in OUTDOORS or air == &"air_notes" else &"song_dream"
	if room.director is TdOverture:
		tune = _overture(room.director as TdOverture)
	elif room.director != null or air == &"air_home":
		tune = &"song_late"
	if is_calm:
		tune = &""
	elif room.director == null and room.is_arena:
		var is_up := is_instance_valid(room.boss) and room.boss.is_alive() and not room.boss.has_stopped
		tune = &"song_king" if is_up else &""
	Sounds.scene(air, tune, is_calm)


static func air_of(theme: DreamTheme) -> StringName:
	var folder := StringName(theme.resource_path.get_base_dir().get_file())
	return BORROW.get(folder, StringName("air_%s" % folder))


static func is_soft() -> bool:
	return Sounds.now(&"air") in OUTDOORS


## 開場：打的時候有音樂，倒下去以後只剩環境聲，標題出來才又有。
static func _overture(show: TdOverture) -> StringName:
	match show.stage:
		TdOverture.Stage.DARK, TdOverture.Stage.FIGHT:
			return &"song_king"
		TdOverture.Stage.TITLE, TdOverture.Stage.DONE:
			return &"song_shop"
	return &""
