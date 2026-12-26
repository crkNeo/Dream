class_name TdHud
extends Control
## 夢裡的介面，都是這間鋪子的東西：裝著夜色的提燈是睡意，櫃台的托盤放技能，
## 撕下來的票根寫這張委託，王的旁邊掛著客人抵押的東西。圖在 hud_art.gd。

const ICONS := preload("res://art/skills/icons.png")
const THINGS := preload("res://art/skills/gear.png")
const ICON := 24.0
## 技能列一格多寬。
const STEP := 32.0
const KEYS: Array[String] = ["左鍵", "右鍵", "Q", "E"]
const PAD_KEYS: Array[String] = ["X", "Y", "RB", "RT"]
const STUB_AT := Vector2(6, 6)
const LANTERN_AT := Vector2(8, 278)
const MAP_AT := Rect2(480, 10, 152, 80)
const TRAY_TOP := 304.0
## 打王時左上只留兩行字，目標排在王的徽章下面，長句才不會碰到。
const SHORT_TALL := 47.0
const BOSS_BAR := Rect2(192, 32, 258, 8)

var room: TdRoom
var finds := FindHud.new()

## 每招剛冷卻好、剛按錯的時間，用來閃一下。
var _ready_flash: Dictionary[int, float] = {}
var _deny_flash: Dictionary[int, float] = {}
var _was_cooling: Dictionary[int, bool] = {}
var _boss_shown := 0.0
## 體力條後面慢慢追上的那一段，看得出剛剛打掉多少。
var _boss_trail := 1.0
var _trail := 1.0
var _clock := 0.0
## 目標換了、撿到東西的那一刻亮一下，關掉聲音也會注意到。
var _seen: Dictionary[StringName, String] = {}
var _pop: Dictionary[StringName, float] = {}

@onready var minimap: TdMinimap = $Minimap


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(finds)
	# 第九晚的手機、過場大圖都在更上面的層，暫停要蓋過它們。
	var top := CanvasLayer.new()
	top.layer = 30
	add_child(top)
	top.add_child(TdPause.create(self))


func _process(delta: float) -> void:
	_clock += delta
	TdMusic.follow(room)
	minimap.visible = room != null and not room.is_building and not _is_fighting()
	if room != null and room.director != null:
		minimap.visible = false
		# 還是要重畫，不然進門那片白光會一直留在畫面上。
		queue_redraw()
		return
	if room != null and room.story != null and room.story.is_deciding():
		minimap.visible = false
	if room != null and not room.is_building:
		_watch_skills(delta)
		var player := room.player
		var left := player.health / player.max_health
		_trail = maxf(move_toward(_trail, left, delta * 0.35), left)
		_watch(&"goal", room.goal_text(), delta)
		_watch(&"limit", str(room.time_left() <= 0.0), delta)
		var found := counts()
		for id: StringName in found:
			_watch(id, str(found[id]), delta)
		if is_instance_valid(room.boss):
			_boss_shown += delta
			var health := room.boss.health / room.boss.max_health
			_boss_trail = maxf(move_toward(_boss_trail, health, delta * 0.25), health)
	queue_redraw()


## 打王時收起小地圖和票根：場地一眼看得完，它們反而會蓋住王和紅色預告。
func _is_fighting() -> bool:
	return is_instance_valid(room.boss) and room.boss.is_alive() and not room.boss.has_stopped


func _watch(id: StringName, now: String, delta: float) -> void:
	_pop[id] = maxf(_pop.get(id, 0.0) - delta * 1.6, 0.0)
	if _seen.get(id, now) != now:
		_pop[id] = 1.0
	_seen[id] = now


func _draw() -> void:
	# 開場沒有介面，由 TdOverture 自己畫。
	if room == null or room.director != null:
		if room != null and room.story != null:
			_draw_veil()
		return
	if room.is_building:
		_draw_falling_asleep()
		return
	var player := room.player
	if room.story != null and room.story.is_deciding():
		_draw_verdict(room.story.verdict)
		_draw_story()
		return
	_draw_waking(player.health / player.max_health)
	var bottom := _draw_stub()
	_draw_goal(bottom)
	_draw_map()
	_draw_lantern(player)
	_draw_skills(player)
	_draw_boss()
	if room.story != null:
		_draw_story()
		return
	var boss_hint := "　B 打王" if room.theme.arena != null else ""
	HudArt.say(self, Vector2(10, 238), "WASD 移動　空白鍵 閃避", HudArt.DIM)
	HudArt.say(self, Vector2(10, 253), "R 換地圖　1～9 換夢" + boss_hint, HudArt.DIM)
	HudArt.say(self, Vector2(10, 268), "F4 光影　F5 減少閃光", HudArt.DIM)
	HudArt.say(self, Vector2(480, 128), "FPS %d" % roundi(Engine.get_frames_per_second()), HudArt.DIM)
	if room.finished:
		var box := Rect2(170, 130, 300, 84)
		draw_rect(box, Color(HudArt.INK, 0.9))
		HudArt.frame(self, box)
		HudArt.say(self, Vector2(190, 156), "離開夢境", HudArt.GOLD)
		var summary := "%d 秒　探索 %d%%" % [roundi(room.elapsed), roundi(room.map.explored_ratio() * 100.0)]
		HudArt.say(self, Vector2(190, 176), summary)
		HudArt.say(self, Vector2(190, 196), "打倒 %d　碎屑 %d　按 R 換一張" % [room.kills, room.shards])


## 每一塊佔的範圍。檢查用它確認最擠的時候也不會疊在一起。
func boxes() -> Dictionary[StringName, Rect2]:
	var player := room.player
	var stub := Rect2(STUB_AT, HudArt.stub_size(_stub_inside()))
	if _is_fighting():
		var row := HudArt.width_of(_tier_text() + "　" + _limit_text())
		stub.size = Vector2(maxf(HudArt.width_of(_dream_name()), row) + 4.0, SHORT_TALL)
	var found: Dictionary[StringName, Rect2] = {
		&"stub": stub,
		&"goal": Rect2(6, stub.end.y + 1.0, HudArt.width_of(room.goal_text()) + 22.0, 16),
		&"rule": Rect2(6, stub.end.y + 17.0, HudArt.width_of(room.theme.rule) + 22.0, 16),
		&"map": MAP_AT.grow(3.0),
		&"counts": Rect2(480, _counts_top() - 2.0, 152, 28),
		&"lantern": Rect2(LANTERN_AT, HudArt.spot(&"lantern_front").size),
		&"tray": _tray_box(player).grow_side(SIDE_BOTTOM, 12.0).grow_side(SIDE_TOP, 14.0),
		&"subtitle": Rect2(120, 253, 400, 18),
	}
	var notes := player.keepsake.notes().size()
	if notes > 0:
		found[&"shoes"] = Rect2(61, 309, notes * 33.0, 40)
	if not player.triggers.is_empty():
		var end := _tray_box(player).end.x + 4.0
		found[&"triggers"] = Rect2(end, 312, player.triggers.size() * 25.0, 24)
	var boons := room.finds.boons.size()
	if boons > 0:
		found[&"boons"] = finds.boon_box(0).merge(finds.boon_box(boons - 1))
	if is_instance_valid(room.boss):
		found.erase(&"map")
		found[&"boss"] = Rect2(BOSS_BAR.position - Vector2(34, 18), Vector2(310, 38))
		var weak := HudArt.width_of((room.boss as TdBoss).data.weak_line, 14)
		found[&"weak"] = Rect2(320.0 - weak * 0.5, 53, weak, 14)
	return found


## 入夢中：提燈慢慢裝滿夜色。
func _draw_falling_asleep() -> void:
	draw_rect(Rect2(0, 0, 640, 360), Color(0.04, 0.035, 0.07))
	var message := "這張夢做不出來，按 R 重試" if room.has_failed else "入夢中……"
	var filled := 0.0 if room.has_failed else 0.55 + sin(_clock * 1.6) * 0.3
	HudArt.lantern(self, Vector2(294, 120), filled, filled, _clock)
	_write_wide(222.0, message, 13, HudArt.TEXT)


## 快醒的時候，天亮的光從畫面邊緣透進來。只在邊上，不蓋住場地裡的攻擊預告。
func _draw_waking(left: float) -> void:
	if left >= HudArt.WAKING:
		return
	var power := (1.0 - left / HudArt.WAKING) * (0.2 + sin(_clock * 3.0) * 0.03)
	var edge := Color(1.0, 0.74, 0.46, power)
	var none := Color(edge, 0.0)
	var outer := [Vector2(0, 0), Vector2(640, 0), Vector2(640, 360), Vector2(0, 360)]
	var inner := [Vector2(46, 34), Vector2(594, 34), Vector2(594, 326), Vector2(46, 326)]
	for index: int in 4:
		var next := (index + 1) % 4
		draw_polygon(
			PackedVector2Array([outer[index], outer[next], inner[next], inner[index]]),
			PackedColorArray([edge, edge, none, none])
		)


# --- 左上：票根和目標 -----------------------------------------------------


## 詞綴排成幾行，每行幾條。寫得下就排在同一行。
func _mark_rows() -> Array[Array]:
	var rows: Array[Array] = []
	if room.story == null:
		return rows
	var used := INF
	for affix: JobAffix in room.job.marks():
		var words := affix.title
		var tint := HudArt.PRINT
		if affix.id == &"limit":
			words = _limit_text()
			if room.time_left() <= 0.0:
				tint = HudArt.PRINT_RED.lerp(Color.WHITE, _pop.get(&"limit", 0.0) as float)
		var wide := HudArt.width_of(words, 11)
		if used + wide > 130.0:
			rows.append([])
			used = 0.0
		rows.back().append([used, words, tint])
		used += wide + 8.0
	return rows


## 限時的那條還剩多久。沒有限時就是空的。
func _limit_text() -> String:
	if room.story == null or room.time_left() == INF:
		return ""
	var left := ceili(room.time_left())
	var words := Commission.RULES.find(&"limit").title
	return words + (" 超時了" if left <= 0 else " %d:%02d" % [floori(left / 60.0), left % 60])


func _dream_name() -> String:
	return room.theme.title if room.story == null else room.story.title()


func _tier_text() -> String:
	return "試跑" if room.story == null else "第 %d 階" % room.job.tier


## 打王時不要紙，只留是誰的夢、第幾階、剩多久。詞綴在暫停裡看得到。
func _draw_short() -> float:
	HudArt.say(self, Vector2(10, 18), _dream_name())
	var wide := HudArt.say(self, Vector2(10, 33), _tier_text() + "　", HudArt.GOLD)
	var pop: float = _pop.get(&"limit", 0.0)
	var tint := Color(1.0, 0.5, 0.5) if room.time_left() <= 0.0 else HudArt.TEXT
	HudArt.say(self, Vector2(10.0 + wide, 33), _limit_text(), tint.lerp(Color.WHITE, pop))
	return STUB_AT.y + SHORT_TALL


func _stub_inside() -> float:
	return 27.0 + _mark_rows().size() * 13.0


## 這是誰的夢、在哪裡、第幾階、有哪些詞綴。回傳票根的下緣。
func _draw_stub() -> float:
	if _is_fighting():
		return _draw_short()
	var rows := _mark_rows()
	var inside := _stub_inside()
	var paper := HudArt.stub(self, STUB_AT, inside)
	var at := paper.position
	HudArt.print_on(self, at + Vector2(0, 13), _dream_name(), 13)
	var where := "試跑" if room.story == null else Commission.PLACES[room.job.place]
	HudArt.print_on(self, at + Vector2(0, 27), where, 11, Color(HudArt.PRINT, 0.8))
	if room.story != null:
		var seal := at + Vector2(paper.size.x - 24.0, 3)
		HudArt.put(self, &"seal", seal)
		var tier := str(room.job.tier)
		var half := HudArt.width_of(tier, 13) * 0.5
		HudArt.print_on(self, seal + Vector2(12.0 - half, 17), tier, 13, HudArt.PRINT_RED)
	for index: int in rows.size():
		for mark: Array in rows[index]:
			var spot := at + Vector2(mark[0] as float, 41.0 + index * 13.0)
			HudArt.print_on(self, spot, mark[1] as String, 11, mark[2] as Color)
	return STUB_AT.y + HudArt.stub_size(inside).y


## 現在要做什麼，和這個夢的規則。
func _draw_goal(top: float) -> void:
	var goal := room.goal_text()
	if goal != "":
		var pop: float = _pop.get(&"goal", 0.0)
		# 墊一條暗底，地板再亮也看得清楚。
		var back := Color(HudArt.INK, 0.4).lerp(Color(HudArt.GOLD, 0.45), pop)
		draw_rect(Rect2(6, top + 1.0, HudArt.width_of(goal) + 22.0, 16), back)
		HudArt.put(self, &"goal", Vector2(8, top + 3.0))
		HudArt.say(self, Vector2(24, top + 13.0), goal, HudArt.GOLD.lerp(Color.WHITE, pop))
	# 王的場地門開了，規則就不算了。
	if room.theme.rule != "" and not (room.is_arena and room.exit_marker.is_open):
		var wide := HudArt.width_of(room.theme.rule) + 22.0
		draw_rect(Rect2(6, top + 17.0, wide, 16), Color(HudArt.INK, 0.4))
		HudArt.put(self, &"rule", Vector2(8, top + 19.0))
		HudArt.say(self, Vector2(24, top + 29.0), room.theme.rule, HudArt.BLUE)


# --- 右上：小地圖和撿到的東西 ---------------------------------------------


func counts() -> Dictionary[StringName, int]:
	var shards := room.shards + (room.story.found if room.story != null and room.is_arena else 0)
	var gear := room.gear_found
	if room.story != null:
		# 重打時撿過的不算。
		shards = maxi(shards - room.job.taken, 0)
		gear = room.story.loot.size()
	return {&"shard": shards, &"bag": gear, &"fallen": room.kills}


func _counts_top() -> float:
	return 10.0 if _is_fighting() else MAP_AT.end.y + 7.0


func counts_bottom() -> float:
	return _counts_top() + 28.0


func _draw_map() -> void:
	if not _is_fighting():
		HudArt.frame(self, MAP_AT)
		for marker: TdMarker in room.markers:
			if room.map.is_seen(TdMap.cell_of(marker.ground)):
				_dot(marker.ground, HudArt.GOLD if marker.is_exit else HudArt.BLUE, 3.0)
		for find: TdFind in room.finds.all:
			if find.is_waiting() and room.map.is_seen(TdMap.cell_of(find.ground)):
				_dot(find.ground, HudArt.INK, 6.0)
				_dot(find.ground, find.tint, 4.0)
		_dot(room.player.ground, HudArt.INK, 6.0)
		_dot(room.player.ground, Color.WHITE, 4.0)
	var at := Vector2(482, _counts_top())
	var found := counts()
	for id: StringName in found:
		var pop: float = _pop.get(id, 0.0)
		HudArt.put(self, id, at - Vector2(0, roundf(pop * 3.0)))
		var tint := HudArt.TEXT.lerp(HudArt.GOLD, pop)
		HudArt.say(self, at + Vector2(16, 10), str(found[id]), tint)
		at.x += 50.0
	if room.story != null and Story.bag.size() + found[&"bag"] >= Gear.RULES.bag_size:
		HudArt.say(self, Vector2(482, _counts_top() + 25.0), "木箱滿了", HudArt.GOLD)


func _dot(ground: Vector2, color: Color, size_px: float) -> void:
	var at := (minimap.position + minimap.locate(ground)).round()
	draw_rect(Rect2(at - Vector2.ONE * size_px * 0.5, Vector2.ONE * size_px), color)


# --- 左下：提燈 -----------------------------------------------------------


func _draw_lantern(player: TdPlayer) -> void:
	HudArt.lantern(self, LANTERN_AT, player.health / player.max_health, _trail, _clock)
	_write_box(Rect2(LANTERN_AT + Vector2(0, 45), Vector2(52, 0)), str(ceili(player.health)), 14)
	_write_box(Rect2(LANTERN_AT + Vector2(0, 75), Vector2(52, 0)), "睡意", 10, HudArt.LIGHT)
	# 身上的傳奇：影子、傘什麼時候能用，走路累積了多少。
	var notes := player.keepsake.notes()
	for index: int in notes.size():
		var at := Vector2(64 + index * 33.0, 312)
		var column := Gear.find_base(notes[index][0] as StringName).icon
		var is_on: bool = notes[index][2]
		draw_texture_rect_region(
			THINGS, Rect2(at, Vector2.ONE * ICON), Rect2(column * ICON, 0, ICON, ICON),
			Color.WHITE if is_on else Color(0.45, 0.42, 0.5)
		)
		HudArt.put(self, &"slot", at - Vector2(3, 3))
		var tint := HudArt.GOLD if is_on else HudArt.DIM
		_write_box(Rect2(at + Vector2(-4, 35), Vector2(STEP, 0)), notes[index][1] as String, 10, tint)


## 委託中：客人的聲音、換場的白光。
func _draw_story() -> void:
	var story := room.story
	if story.subtitle_left > 0.0:
		var fade := minf(story.subtitle_left, 1.0)
		var shown := floori((TdStory.BARK_TIME - story.subtitle_left) * 14.0)
		# 主角自己的聲音是燈的顏色，旁白比較淡，客人是原本的暖色。
		var tint := Color(1.0, 0.86, 0.72)
		if story.speaker == StoryLines.KEEPER:
			tint = HudArt.LIGHT
		elif story.speaker == StoryLines.NONE:
			tint = Color(0.8, 0.8, 0.9)
		_write_wide(268.0, story.subtitle.left(shown), 15, Color(tint, fade))
	_draw_veil()


## 進門、出門那片白光。
func _draw_veil() -> void:
	if room.story.veil > 0.0:
		draw_rect(Rect2(0, 0, 640, 360), Color(0.75, 0.97, 0.94, room.story.veil))


## 王停下來了：其他介面都收起來，只留兩條路。兩行一樣大、一樣亮，不偏哪一邊。
func _draw_verdict(verdict: TdVerdict) -> void:
	for top: float in [0.0, 332.0]:
		draw_rect(Rect2(0, top, 640, 28), Color(HudArt.INK, 0.92))
	if verdict.stage == TdVerdict.Stage.TRUTH:
		var next := "%s　下一句" % ("B" if InputSetup.using_pad else "F")
		HudArt.hint(self, Vector2(590, 350), next, HudArt.DIM)
	if verdict.stage != TdVerdict.Stage.CHOICE:
		return
	var keys := ["X", "B"] if InputSetup.using_pad else ["左鍵", "F"]
	var them := TdVerdict.them(room.job.client_id)
	for side: int in StoryLines.WAYS.size():
		var box := verdict_box(side)
		HudArt.panel(self, &"plate", box)
		var done := box.grow(-3.0)
		done.size.x = roundf(done.size.x * verdict.parts[side])
		draw_rect(done, Color(HudArt.BRASS, 0.75))
		HudArt.say(self, box.position + Vector2(12, 17), "按住", HudArt.GOLD, 14)
		HudArt.cap(self, box.position + Vector2(46, 17), keys[side] as String)
		HudArt.say(self, box.position + Vector2(96, 17), StoryLines.WAYS[side] % them, HudArt.TEXT, 14)


func verdict_box(side: int) -> Rect2:
	return Rect2(184, 270 + side * 28, 272, 24)


# --- 下方：技能 -----------------------------------------------------------


## 冷卻好的瞬間亮一下，沒好就按會抖一下。
func _watch_skills(delta: float) -> void:
	var player := room.player
	if not player.skill_denied.is_connected(_on_skill_denied):
		player.skill_denied.connect(_on_skill_denied)
	# 用技能本身當鑰匙，換 Q 的時候才不會亂閃。
	for skill: Skill in player.skills + player.spare:
		var id := skill.get_instance_id()
		var is_cooling := skill.cooldown_left > 0.0
		if _was_cooling.get(id, false) and not is_cooling:
			_ready_flash[id] = 1.0
		_was_cooling[id] = is_cooling
		_ready_flash[id] = maxf(_ready_flash.get(id, 0.0) - delta * 2.6, 0.0)
		_deny_flash[id] = maxf(_deny_flash.get(id, 0.0) - delta * 4.0, 0.0)


func _on_skill_denied(skill: Skill) -> void:
	Sounds.play(&"no")
	_deny_flash[skill.get_instance_id()] = 1.0


## 第一格圖示的左緣。
func _skills_left(player: TdPlayer) -> float:
	return roundf(320.0 - ((player.skills.size() + 1) * STEP - 8.0) * 0.5) + 14.0


func _tray_box(player: TdPlayer) -> Rect2:
	var left := _skills_left(player)
	return Rect2(left - 42.0, TRAY_TOP, (player.skills.size() + 1) * STEP + 46.0, 40)


## 冷卻中會變暗，亮的部分由下往上補滿。
func _draw_skills(player: TdPlayer) -> void:
	var total := player.skills.size() + 1
	var left := _skills_left(player)
	var tray := _tray_box(player)
	# 打王時底板變淡，下面的王和預告才看得到。
	HudArt.tray(self, tray, Color(1, 1, 1, 0.45 if _is_fighting() else 1.0))
	_draw_dodge(Vector2(left - 31.0, TRAY_TOP + 11.0), player)
	if room.theme.dims_in > 0.0:
		# 手電筒剩多亮，貼在提燈那一格上面。
		var spot := Vector2(left - 3.0, TRAY_TOP - 14.0)
		HudArt.put(self, &"glow", spot)
		draw_rect(Rect2(spot + Vector2(14, 3), Vector2(34, 7)), HudArt.INK)
		draw_rect(Rect2(spot + Vector2(15, 4), Vector2(32, 5)), Color(0.26, 0.2, 0.2))
		draw_rect(Rect2(spot + Vector2(15, 4), Vector2(roundf(32.0 * player.glow), 5)), HudArt.LIGHT)
	var keys := PAD_KEYS if InputSetup.using_pad else KEYS
	for index: int in total:
		var skill: Skill = null if index == 0 else player.skills[index - 1]
		var at := Vector2(left + index * STEP, TRAY_TOP + 8.0)
		_draw_skill(at, skill, player)
		if index - 1 == TdPlayer.SWAP_SLOT and not player.spare.is_empty():
			_draw_spare(at, player)
		_write_box(Rect2(at + Vector2(-4, 43), Vector2(STEP, 0)), keys[index], 11)
	for index: int in player.triggers.size():
		var side := Vector2(tray.end.x + 7.0 + index * 25.0, TRAY_TOP + 11.0)
		_draw_trigger(side, player.triggers[index])


func _draw_skill(at: Vector2, skill: Skill, player: TdPlayer) -> void:
	var id := 0 if skill == null else skill.get_instance_id()
	var deny: float = _deny_flash.get(id, 0.0)
	at.x += roundf(sin(deny * 22.0) * 2.0 * deny)
	var box := Rect2(at, Vector2.ONE * ICON)
	var column := 0 if skill == null else skill.data.icon
	draw_texture_rect_region(ICONS, box, Rect2(column * ICON, 0, ICON, ICON))
	if skill != null and skill.cooldown_left > 0.0:
		var hidden := ceilf(ICON * skill.cooldown_left / skill.cooldown())
		draw_rect(box, Color(0.03, 0.02, 0.06, 0.45))
		draw_rect(Rect2(at, Vector2(ICON, hidden)), Color(0.03, 0.02, 0.06, 0.5))
		var left_text := "%d" % ceili(skill.cooldown_left)
		if skill.cooldown_left < 1.0:
			left_text = "%.1f" % skill.cooldown_left
		_write_box(Rect2(at + Vector2(0, 17), box.size), left_text, 14)
	elif skill != null and player.skill_wait_left() > 0.0:
		# 兩招之間的短間隔：整格稍暗，下緣一條細線往左收。
		var part := minf(player.skill_wait_left() / maxf(player.tuning.skill_gap, 0.01), 1.0)
		draw_rect(box, Color(0.03, 0.02, 0.06, 0.35))
		draw_rect(Rect2(at + Vector2(0, ICON - 2.0), Vector2(ICON * part, 2)), Color(0.8, 0.6, 1.0))
	if skill != null and player.is_lit:
		draw_rect(box, Color(0.82, 0.95, 1.0, 0.55))
	if skill != null and skill == player.forgotten:
		_draw_note(box)
		_write_box(Rect2(at + Vector2(0, 18), box.size), "？", 15)
	var glow: float = _ready_flash.get(id, 0.0)
	if glow > 0.0:
		draw_rect(box, Color(1.0, 0.95, 1.0, glow * 0.45))
	if deny > 0.0:
		draw_rect(box, Color(1.0, 0.25, 0.3, deny * 0.45))
	HudArt.put(self, &"slot", at - Vector2(3, 3))
	if glow > 0.0:
		var grow := roundf((1.0 - glow) * 5.0) + 3.0
		draw_rect(box.grow(grow), Color(0.92, 0.78, 1.0, glow), false, 2.0)
	_draw_links(at, player.links_of(Story.LANTERN if skill == null else skill.data.id))


func _draw_dodge(at: Vector2, player: TdPlayer) -> void:
	HudArt.put(self, &"dash", at)
	var wait := player.tuning.dodge_cooldown * (1.0 - player.talents.total(&"dodge"))
	if wait > 0.0 and player.dodge_cooldown_left > 0.0:
		var hidden := ceilf(18.0 * minf(player.dodge_cooldown_left / wait, 1.0))
		draw_rect(Rect2(at, Vector2(18, 18)), Color(0.03, 0.02, 0.06, 0.4))
		draw_rect(Rect2(at, Vector2(18, hidden)), Color(0.03, 0.02, 0.06, 0.5))
	HudArt.put(self, &"slot_small", at - Vector2(3, 3))
	var key := "A" if InputSetup.using_pad else "空白"
	_write_box(Rect2(at + Vector2(-7, 40), Vector2(STEP, 0)), key, 11)


## 技能列右邊的小圖示：會自己放的招。剛放出來亮一下，冷卻時變暗。
func _draw_trigger(at: Vector2, trigger: Trigger) -> void:
	var box := Rect2(at, Vector2.ONE * 18.0)
	var skill := trigger.skill
	HudArt.put(self, &"slot_small", at - Vector2(3, 3), trigger.support.tint.lightened(0.35))
	draw_texture_rect_region(ICONS, box, Rect2(skill.data.icon * ICON, 0, ICON, ICON))
	if skill.cooldown_left <= 0.0:
		return
	var rest := trigger.rest()
	var left := clampf(skill.cooldown_left / rest, 0.0, 1.0)
	draw_rect(Rect2(at, Vector2(18.0, 18.0 * left)), Color(0.03, 0.02, 0.06, 0.7))
	var glow := maxf(1.0 - (rest - skill.cooldown_left) * 4.0, 0.0)
	if glow > 0.0:
		draw_rect(box.grow(3.0), Color(trigger.support.tint, glow), false, 2.0)


## 格子下緣鑲的寶石：接了哪些輔助。
func _draw_links(at: Vector2, links: SupportSet) -> void:
	var left := at.x + 12.0 - links.all.size() * 4.5
	for index: int in links.all.size():
		var spot := Vector2(floorf(left) + index * 9.0, at.y + 21.0)
		HudArt.put(self, &"gem", spot)
		var tint := links.all[index].tint
		draw_rect(Rect2(spot + Vector2(3, 2), Vector2(3, 5)), tint)
		draw_rect(Rect2(spot + Vector2(2, 3), Vector2(5, 3)), tint)
		draw_rect(Rect2(spot + Vector2(3, 3), Vector2(1, 1)), Color.WHITE)


## 被忘掉的招，圖示蓋成一張空白的便條。
func _draw_note(box: Rect2) -> void:
	draw_rect(box, Color(0.95, 0.86, 0.52))
	draw_rect(Rect2(box.position, Vector2(box.size.x, box.size.y / 6.0)), Color(0.80, 0.68, 0.36))


## Q 上面的小圖示：按 Tab 會換成它。
func _draw_spare(at: Vector2, player: TdPlayer) -> void:
	var next := player.spare[0]
	var box := Rect2(at + Vector2(3, -29), Vector2.ONE * 18.0)
	draw_texture_rect_region(ICONS, box, Rect2(next.data.icon * ICON, 0, ICON, ICON))
	if next.cooldown_left > 0.0:
		draw_rect(box, Color(0.03, 0.02, 0.06, 0.6))
	if next == player.forgotten:
		_draw_note(box)
	HudArt.put(self, &"slot_small", box.position - Vector2(3, 3))
	var swap_key := "↑" if InputSetup.using_pad else "Tab"
	HudArt.say(self, box.position + Vector2(24, 13), swap_key, HudArt.TEXT, 11)


# --- 上方：王 -------------------------------------------------------------


## 王的名字、體力、著迷和破綻倒數。
func _draw_boss() -> void:
	var boss := room.boss
	if not _is_fighting() or boss.state == TdEnemy.State.SLEEP:
		_boss_shown = 0.0
		return
	var data := (boss as TdBoss).data
	var bar := BOSS_BAR
	# 剛醒來時名字放大，看清楚之後縮成標題。
	var intro := clampf(2.2 - _boss_shown, 0.0, 1.0)
	_write_wide(27.0, data.title, 13, HudArt.TEXT)
	if intro > 0.0:
		_write_wide(150.0, data.title, 26, Color(1.0, 0.86, 0.78, intro))
	var is_weak := boss.is_weak()
	draw_rect(bar.grow(4.0), HudArt.INK)
	draw_rect(bar.grow(3.0), HudArt.LIGHT if is_weak else HudArt.BRASS)
	draw_rect(bar.grow(1.0), HudArt.INK)
	var health := boss.health / boss.max_health
	var tint := Color(1.0, 0.72, 0.3) if is_weak else Color(0.80, 0.17, 0.24)
	var seen := bar
	seen.size.x = roundf(bar.size.x * _boss_trail)
	draw_rect(seen, Color(0.62, 0.52, 0.45))
	seen.size.x = roundf(bar.size.x * health)
	draw_rect(seen, tint)
	# 上緣亮、下緣暗，像一管玻璃。
	seen.size.y = 2.0
	draw_rect(seen, tint.lightened(0.4))
	seen.position.y += 6.0
	draw_rect(seen, tint.darkened(0.35))
	# 一半的地方有一道刻度，過了就會多一招。
	var middle := bar.position + Vector2(bar.size.x * 0.5 - 1.0, -4)
	draw_rect(Rect2(middle, Vector2(3, 16)), HudArt.INK)
	draw_rect(Rect2(middle + Vector2(1, 1), Vector2(1, 14)), HudArt.LIGHT)
	HudArt.put_flipped(self, &"bar_end", Vector2(bar.end.x, bar.position.y - 4.0), Vector2(-1, 1))
	var medal := bar.position + Vector2(-32, -13)
	HudArt.put(self, &"medal", medal)
	# 圖示有自己的邊框，只取中間那塊放進圓框。
	var thing := Rect2(data.emblem * ICON + 3.0, 3, 18, 18)
	draw_texture_rect_region(THINGS, Rect2(medal + Vector2(8, 8), Vector2(18, 18)), thing)
	var low := bar.position + Vector2(8, 14)
	if boss.charm_ratio() > 0.0:
		var charm := roundf(120.0 * minf(boss.charm_ratio(), 1.0))
		draw_rect(Rect2(low - Vector2.ONE, Vector2(122, 5)), HudArt.INK)
		draw_rect(Rect2(low, Vector2(charm, 3)), Color(1.0, 0.45, 0.68))
	for index: int in boss.panic_count():
		var pip := Vector2(bar.end.x - 8.0 - index * 6.0, low.y - 1.0)
		draw_rect(Rect2(pip, Vector2(5, 6)), HudArt.INK)
		draw_rect(Rect2(pip + Vector2.ONE, Vector2(3, 4)), Color(0.78, 0.5, 1.0))
	if is_weak:
		_write_wide(64.0, data.weak_line, 14, Color(1.0, 0.82, 0.4))


func _write_wide(height: float, text: String, font_size: int, color: Color) -> void:
	_write_box(Rect2(0, height, 640, 0), text, font_size, color)


## 寫在這塊的正中間，box 的上緣是字的底線。
func _write_box(box: Rect2, text: String, font_size: int, color := HudArt.TEXT) -> void:
	var font := ThemeDB.fallback_font
	var middle := HORIZONTAL_ALIGNMENT_CENTER
	var shade := Color(HudArt.INK, color.a)
	draw_string_outline(font, box.position, text, middle, box.size.x, font_size, 4, shade)
	draw_string(font, box.position, text, middle, box.size.x, font_size, color)
