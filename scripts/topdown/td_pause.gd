class_name TdPause
extends Control
## 夢裡的暫停。有的夢停著不動會受傷，總要能停下來接個電話。音量也在這裡調。

var _hud: TdHud
var _volume := VolumeRows.new()


static func create(on: TdHud) -> TdPause:
	var pause := TdPause.new()
	pause._hud = on
	return pause


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


## 暫停中回到別的場景，不能把停住的狀態帶過去。
func _exit_tree() -> void:
	get_tree().paused = false


func _process(_delta: float) -> void:
	if not visible or not InputSetup.using_pad:
		return
	if _volume.push(Input.get_vector("move_left", "move_right", "move_up", "move_down")):
		queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if visible and _volume.handle(event):
		queue_redraw()
		get_viewport().set_input_as_handled()
		return
	if not event.is_action_pressed("cancel") or event.is_echo():
		return
	var room := _hud.room
	# 換場的白光不等人，那時候不能停。
	if not visible and (room == null or room.is_building or _is_leaving(room)):
		return
	visible = not visible
	Sounds.play(&"ui_page" if visible else &"ui_back")
	get_tree().paused = visible
	get_viewport().set_input_as_handled()


func _is_leaving(room: TdRoom) -> bool:
	return room.story != null and room.story.is_leaving()


## 停下來的時候，把這個夢要做什麼、每個鍵是哪一招都寫清楚。
func _draw() -> void:
	draw_rect(Rect2(0, 0, 640, 360), Color(0.02, 0.02, 0.05, 0.62))
	var hud := _hud
	var room := hud.room
	if room == null:
		return
	var pad := InputSetup.using_pad
	if room.director != null:
		# 開場什麼都不說明，只寫怎麼回去。
		var words := "暫停　按 %s 繼續" % ("Back" if pad else "Esc")
		HudArt.hint(self, Vector2(320, 164), words, HudArt.GOLD, 16)
		_volume.draw(self, Rect2(180, 190, 280, 50))
		return
	_volume.draw(self, Rect2(180, 296, 280, 50))
	var box := Rect2(180, 48, 280, 246)
	HudArt.panel(self, &"plate", box)
	HudArt.frame(self, box.grow(-2.0))
	# 名字寫在一張紙上，釘在牌子的上緣。
	var tab := Rect2(270, 38, 100, 32)
	HudArt.panel(self, &"page", tab)
	HudArt.center(self, Rect2(tab.position + Vector2(0, 22), tab.size), "暫停", 18, HudArt.PRINT)
	var at := box.position + Vector2(18, 50)
	var lines: Array[Array] = [
		[&"goal", room.goal_text(), HudArt.GOLD], [&"rule", room.theme.rule, HudArt.BLUE],
	]
	for line: Array in lines:
		if line[1] != "":
			HudArt.put(self, line[0] as StringName, at - Vector2(0, 10))
			HudArt.say(self, at + Vector2(17, 0), line[1] as String, line[2] as Color)
			at.y += 17.0
	draw_rect(Rect2(at - Vector2(0, 7), Vector2(244, 1)), Color(HudArt.BRASS, 0.7))
	at.y = _draw_totals(at + Vector2(0, 11), hud)
	var rows: Array[Array] = [
		["左搖桿" if pad else "WASD", "移動"], ["A" if pad else "空白", "閃避"],
	]
	var keys := TdHud.PAD_KEYS if pad else TdHud.KEYS
	rows.append([keys[0], "揮打"])
	for index: int in room.player.skills.size():
		rows.append([keys[index + 1], room.player.skills[index].data.title])
	for index: int in rows.size():
		var spot := at + Vector2(124.0 * (index % 2), 18.0 * floorf(index / 2.0))
		var wide := HudArt.cap(self, spot, rows[index][0] as String)
		HudArt.say(self, spot + Vector2(maxf(wide + 5.0, 42.0), 0), rows[index][1] as String)
	_draw_boons(room.finds.boons)
	var key := "Back" if pad else "Esc"
	HudArt.hint(self, box.position + Vector2(140, 232), "按 %s 繼續" % key)


## 平常只有小圖示的東西，在這裡寫出名字：撿了多少、第幾階、有哪些詞綴。
func _draw_totals(at: Vector2, hud: TdHud) -> float:
	var found := hud.counts()
	var words := "碎屑 %d　裝備 %d　打倒 %d" % [found[&"shard"], found[&"bag"], found[&"fallen"]]
	if hud.room.story != null:
		words += "　第 %d 階" % hud.room.job.tier
	HudArt.say(self, at, words)
	at.y += 17.0
	if hud.room.story != null:
		var titles: Array[String] = []
		for affix: JobAffix in hud.room.job.marks():
			titles.append(affix.title)
		for index: int in range(0, titles.size(), 3):
			HudArt.say(self, at, "　".join(titles.slice(index, index + 3)), HudArt.DIM)
			at.y += 17.0
	draw_rect(Rect2(at - Vector2(0, 9), Vector2(244, 1)), Color(HudArt.BRASS, 0.7))
	return at.y + 10.0


## 這一場拿到的強化，寫在旁邊另一張紙上。最多三樣。
func _draw_boons(boons: Array[RunBoon]) -> void:
	if boons.is_empty():
		return
	var tall := 34.0
	for boon: RunBoon in boons:
		tall += 22.0 + 13.0 * (boon.gains(true).size() + boon.pawned().size())
	var box := Rect2(466, 48, 168, tall)
	HudArt.panel(self, &"plate", box)
	HudArt.frame(self, box.grow(-2.0))
	var at := box.position + Vector2(12, 20)
	HudArt.say(self, at, "只在這一場", HudArt.DIM)
	for boon: RunBoon in boons:
		at.y += 20.0
		HudArt.say(self, at, boon.title, boon.tint.lerp(Color.WHITE, 0.25), 13)
		for line: String in boon.gains(true):
			at.y += 13.0
			HudArt.say(self, at, line, HudArt.TEXT, 10)
		for line: String in boon.pawned():
			at.y += 13.0
			HudArt.say(self, at, line, Color(1.0, 0.6, 0.55), 10)
		at.y += 2.0
