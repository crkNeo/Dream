class_name TdHud
extends Control
## 睡意、目標、小地圖。

const TEXT := Color(0.93, 0.9, 0.84)
const DIM := Color(0.93, 0.9, 0.84, 0.6)
const ICONS := preload("res://art/skills/icons.png")
const ICON := 24.0
const KEYS: Array[String] = ["左鍵", "右鍵", "Q", "E"]
const PAD_KEYS: Array[String] = ["X", "Y", "RB", "RT"]

var room: TdRoom

## 每招剛冷卻好、剛按錯的時間，用來閃一下。
var _ready_flash: Dictionary[int, float] = {}
var _deny_flash: Dictionary[int, float] = {}
var _was_cooling: Dictionary[int, bool] = {}
var _boss_shown := 0.0
## 體力條後面慢慢追上的那一段，看得出剛剛打掉多少。
var _boss_trail := 1.0

@onready var minimap: TdMinimap = $Minimap


func _ready() -> void:
	add_child(TdPause.new())


func _process(delta: float) -> void:
	minimap.visible = room != null and not room.is_building
	if room != null:
		_watch_skills(delta)
		if is_instance_valid(room.boss):
			_boss_shown += delta
			var health := room.boss.health / room.boss.max_health
			_boss_trail = maxf(move_toward(_boss_trail, health, delta * 0.25), health)
	queue_redraw()


func _draw() -> void:
	if room == null:
		return
	if room.is_building:
		draw_rect(Rect2(0, 0, 640, 360), Color(0.04, 0.035, 0.07))
		var message := "這張夢做不出來，按 R 重試" if room.has_failed else "入夢中……"
		_write(Vector2(272, 184), message, TEXT)
		return
	var player := room.player
	draw_rect(Rect2(12, 12, 164, 12), Color(0, 0, 0, 0.6))
	draw_rect(Rect2(14, 14, 160.0 * player.health / player.max_health, 8), Color(0.55, 0.6, 0.95))
	_write(Vector2(182, 23), "睡意 %d" % ceili(player.health), TEXT)
	var ready_ratio := 1.0
	var wait := player.tuning.dodge_cooldown * (1.0 - player.talents.total(&"dodge"))
	if wait > 0.0:
		ready_ratio = 1.0 - player.dodge_cooldown_left / wait
	draw_rect(Rect2(12, 28, 84, 6), Color(0, 0, 0, 0.6))
	var bar := Color(0.45, 0.85, 0.7) if ready_ratio >= 1.0 else Color(0.4, 0.45, 0.5)
	draw_rect(Rect2(13, 29, 82.0 * ready_ratio, 4), bar)
	_write(Vector2(102, 36), "閃避", DIM)
	var title := room.theme.title if room.story == null else room.story.title()
	_write(Vector2(480, 102), title, TEXT)
	var shards := room.shards + (room.story.found if room.story != null and room.is_arena else 0)
	var gear := "%d" % room.gear_found
	if room.story != null:
		# 重打時撿過的不算。
		shards = maxi(shards - room.job.taken, 0)
		gear = "%d" % room.story.loot.size()
		if Story.bag.size() + room.story.loot.size() >= Gear.RULES.bag_size:
			gear += "（木箱滿了）"
	_write(Vector2(12, 56), "碎屑 %d　裝備 %s　打倒 %d" % [shards, gear, room.kills], TEXT)
	_write(Vector2(12, 72), room.goal_text(), Color(1.0, 0.85, 0.5))
	_write(Vector2(12, 88), room.theme.rule, Color(0.72, 0.86, 1.0))
	if room.theme.dims_in > 0.0:
		# 手電筒剩多亮，貼在提燈的圖示上面。
		var spot := Vector2(_skills_left(player), 308)
		draw_rect(Rect2(spot, Vector2(ICON, 4)), Color(0, 0, 0, 0.7))
		draw_rect(Rect2(spot, Vector2(ICON * player.glow, 4)), Color(1.0, 0.86, 0.5))
	_draw_skills(player)
	_draw_markers()
	_draw_boss()
	if room.story != null:
		_draw_job()
		_draw_story(player)
		return
	_write(Vector2(12, 321), "WASD 移動　空白鍵 閃避", DIM)
	var boss_hint := "　B 打王" if room.theme.arena != null else ""
	_write(Vector2(12, 336), "R 換地圖　1～8 換夢" + boss_hint, DIM)
	_write(Vector2(12, 351), "F4 光影　F5 減少閃光", DIM)
	_write(Vector2(480, 118), "FPS %d" % roundi(Engine.get_frames_per_second()), DIM)
	if room.finished:
		draw_rect(Rect2(170, 130, 300, 84), Color(0, 0, 0, 0.75))
		_write(Vector2(190, 156), "離開夢境", Color(1.0, 0.85, 0.5))
		var summary := "%d 秒　探索 %d%%" % [roundi(room.elapsed), roundi(room.map.explored_ratio() * 100.0)]
		_write(Vector2(190, 176), summary, TEXT)
		_write(Vector2(190, 196), "打倒 %d　碎屑 %d　按 R 換一張" % [room.kills, room.shards], TEXT)


## 小地圖下面：在哪張地圖、第幾階、有哪些詞綴。
func _draw_job() -> void:
	var where := Commission.PLACES[room.job.place]
	_write(Vector2(480, 117), "%s　第 %d 階" % [where, room.job.tier], TEXT)
	var marks := room.job.marks()
	for index: int in marks.size():
		var words := marks[index].title
		var tint := TEXT
		if marks[index].id == &"limit":
			var left := ceili(room.time_left())
			words += "　超時了" if left <= 0 else "　%d:%02d" % [floori(left / 60.0), left % 60]
			tint = Color(1.0, 0.6, 0.6) if left <= 0 else Color(1.0, 0.85, 0.5)
		_write(Vector2(480, 132 + index * 14), words, tint)


## 委託中：客人的聲音、鞋子累積的力道、換場的白光。
func _draw_story(player: TdPlayer) -> void:
	var story := room.story
	if player.has_shoes and player.stride > 0.02:
		_write(Vector2(12, 104), "夜班鞋　+%d%%" % roundi(player.stride * 100.0), Color(1.0, 0.6, 0.6))
	if story.subtitle_left > 0.0:
		var fade := minf(story.subtitle_left, 1.0)
		var shown := floori((TdStory.BARK_TIME - story.subtitle_left) * 14.0)
		_write_wide(268.0, story.subtitle.left(shown), 15, Color(1.0, 0.86, 0.72, fade))
	if story.veil > 0.0:
		draw_rect(Rect2(0, 0, 640, 360), Color(0.75, 0.97, 0.94, story.veil))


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
	_deny_flash[skill.get_instance_id()] = 1.0


## 畫面下方的技能列。冷卻中會變暗，亮的部分由下往上補滿。
func _skills_left(player: TdPlayer) -> float:
	return roundf(320.0 - ((player.skills.size() + 1) * (ICON + 8.0) - 8.0) * 0.5)


func _draw_skills(player: TdPlayer) -> void:
	var total := player.skills.size() + 1
	var left := _skills_left(player)
	for index: int in total:
		var at := Vector2(left + index * (ICON + 8.0), 314)
		var skill: Skill = null if index == 0 else player.skills[index - 1]
		var id := 0 if skill == null else skill.get_instance_id()
		var deny: float = _deny_flash.get(id, 0.0)
		at.x += roundf(sin(deny * 22.0) * 2.0 * deny)
		var column := 0 if skill == null else skill.data.icon
		var source := Rect2(column * ICON, 0, ICON, ICON)
		draw_rect(Rect2(at - Vector2.ONE, Vector2.ONE * (ICON + 2.0)), Color(0, 0, 0, 0.6))
		draw_texture_rect_region(ICONS, Rect2(at, Vector2.ONE * ICON), source)
		if skill != null and skill.cooldown_left > 0.0:
			var hidden := ceilf(ICON * skill.cooldown_left / skill.cooldown())
			draw_rect(Rect2(at, Vector2(ICON, ICON)), Color(0.03, 0.02, 0.06, 0.45))
			draw_rect(Rect2(at, Vector2(ICON, hidden)), Color(0.03, 0.02, 0.06, 0.5))
			var left_text := "%d" % ceili(skill.cooldown_left)
			if skill.cooldown_left < 1.0:
				left_text = "%.1f" % skill.cooldown_left
			_write_middle(at + Vector2(0, 17), left_text, 14, TEXT)
		elif skill != null and player.skill_wait_left() > 0.0:
			# 兩招之間的短間隔：整格稍暗，下緣一條細線往左收。
			var part := minf(player.skill_wait_left() / maxf(player.tuning.skill_gap, 0.01), 1.0)
			draw_rect(Rect2(at, Vector2(ICON, ICON)), Color(0.03, 0.02, 0.06, 0.35))
			draw_rect(Rect2(at + Vector2(0, ICON - 2.0), Vector2(ICON * part, 2)), Color(0.8, 0.6, 1.0))
		if skill != null and player.is_lit:
			draw_rect(Rect2(at, Vector2(ICON, ICON)), Color(0.82, 0.95, 1.0, 0.55))
		if skill != null and skill == player.forgotten:
			_draw_note(Rect2(at, Vector2.ONE * ICON))
			_write_middle(at + Vector2(0, 18), "？", 15, TEXT)
		_draw_links(at, player.links_of(Story.LANTERN if skill == null else skill.data.id))
		var glow: float = _ready_flash.get(id, 0.0)
		if glow > 0.0:
			var grow := roundf((1.0 - glow) * 5.0) + 1.0
			var frame := Rect2(at, Vector2.ONE * ICON).grow(grow)
			draw_rect(frame, Color(0.92, 0.78, 1.0, glow), false, 2.0)
			draw_rect(Rect2(at, Vector2.ONE * ICON), Color(1.0, 0.95, 1.0, glow * 0.45))
		if deny > 0.0:
			draw_rect(Rect2(at, Vector2.ONE * ICON), Color(1.0, 0.25, 0.3, deny * 0.45))
		if index - 1 == TdPlayer.SWAP_SLOT and not player.spare.is_empty():
			_draw_spare(at, player)
		var keys := PAD_KEYS if player.using_pad else KEYS
		_write_middle(at + Vector2(0, 37), keys[index], 11, DIM)

	var side := Vector2(left + total * (ICON + 8.0) + 4.0, 320)
	for index: int in player.triggers.size():
		_draw_trigger(side + Vector2(index * 24.0, 0), player.triggers[index])


## 技能列右邊的小圖示：會自己放的招。剛放出來亮一下，冷卻時變暗。
func _draw_trigger(at: Vector2, trigger: Trigger) -> void:
	var box := Rect2(at, Vector2.ONE * 18.0)
	var skill := trigger.skill
	draw_rect(box.grow(1.0), Color(trigger.support.tint, 0.85))
	draw_texture_rect_region(ICONS, box, Rect2(skill.data.icon * ICON, 0, ICON, ICON))
	if skill.cooldown_left <= 0.0:
		return
	var rest := trigger.rest()
	var left := clampf(skill.cooldown_left / rest, 0.0, 1.0)
	draw_rect(Rect2(at, Vector2(18.0, 18.0 * left)), Color(0.03, 0.02, 0.06, 0.7))
	var glow := maxf(1.0 - (rest - skill.cooldown_left) * 4.0, 0.0)
	if glow > 0.0:
		draw_rect(box.grow(3.0), Color(trigger.support.tint, glow), false, 2.0)


## 圖示左下角的小點：接了哪些輔助。
func _draw_links(at: Vector2, links: SupportSet) -> void:
	for index: int in links.all.size():
		var spot := at + Vector2(4.0 + index * 7.0, ICON - 4.0)
		draw_circle(spot, 3.4, Color(0.03, 0.02, 0.06))
		draw_circle(spot, 2.4, links.all[index].tint)


## 被忘掉的招，圖示蓋成一張空白的便條。
func _draw_note(box: Rect2) -> void:
	draw_rect(box, Color(0.95, 0.86, 0.52))
	draw_rect(Rect2(box.position, Vector2(box.size.x, box.size.y / 6.0)), Color(0.80, 0.68, 0.36))


## Q 上面的小圖示：按 Tab 會換成它。
func _draw_spare(at: Vector2, player: TdPlayer) -> void:
	var next := player.spare[0]
	var corner := at + Vector2(6, -16)
	var box := Rect2(corner, Vector2.ONE * 12.0)
	draw_rect(box.grow(1.0), Color(0, 0, 0, 0.6))
	draw_texture_rect_region(ICONS, box, Rect2(next.data.icon * ICON, 0, ICON, ICON))
	if next.cooldown_left > 0.0:
		draw_rect(box, Color(0.03, 0.02, 0.06, 0.6))
	if next == player.forgotten:
		_draw_note(box)
	var swap_key := "↑" if player.using_pad else "Tab"
	_write_middle(corner + Vector2(-6, -3), swap_key, 10, DIM)


func _write_middle(at: Vector2, text: String, font_size: int, color: Color) -> void:
	var font := ThemeDB.fallback_font
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, ICON, font_size, 3, Color.BLACK)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, ICON, font_size, color)


## 王的名字、體力、著迷和破綻倒數。
func _draw_boss() -> void:
	var boss := room.boss
	if not is_instance_valid(boss) or not boss.is_alive() or boss.state == TdEnemy.State.SLEEP:
		_boss_shown = 0.0
		return
	var left := 190.0
	var width := 260.0
	# 剛醒來時名字放大，看清楚之後縮成標題。
	var intro := clampf(2.2 - _boss_shown, 0.0, 1.0)
	_write_wide(28.0, boss.data.title, 13, TEXT)
	if intro > 0.0:
		_write_wide(150.0, boss.data.title, 26, Color(1.0, 0.86, 0.78, intro))
	draw_rect(Rect2(left - 2.0, 33, width + 4.0, 10), Color(0, 0, 0, 0.7))
	var health := boss.health / boss.max_health
	var tint := Color(1.0, 0.72, 0.3) if boss.is_weak() else Color(0.86, 0.22, 0.28)
	draw_rect(Rect2(left, 35, width * _boss_trail, 6), Color(1.0, 0.86, 0.7, 0.5))
	draw_rect(Rect2(left, 35, width * health, 6), tint)
	draw_rect(Rect2(left + width * 0.5 - 0.5, 34, 1, 8), Color(1, 1, 1, 0.55))
	if boss.charm_ratio() > 0.0:
		draw_rect(Rect2(left, 44, width * minf(boss.charm_ratio(), 1.0), 2), Color(1.0, 0.45, 0.68))
	for index: int in boss.panic_count():
		draw_rect(Rect2(left + index * 5.0, 48, 3, 4), Color(0.78, 0.5, 1.0))
	if boss.is_weak():
		_write_wide(62.0, (boss as TdBoss).data.weak_line, 14, Color(1.0, 0.82, 0.4))


func _write_wide(height: float, text: String, font_size: int, color: Color) -> void:
	var font := ThemeDB.fallback_font
	var at := Vector2(0, height)
	var shade := Color(0, 0, 0, color.a)
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, 640, font_size, 4, shade)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, 640, font_size, color)


func _draw_markers() -> void:
	for marker: TdMarker in room.markers:
		if room.map.is_seen(TdMap.cell_of(marker.ground)):
			var color := Color(1.0, 0.8, 0.4) if marker.is_exit else Color(0.7, 0.9, 1.0)
			_dot(marker.ground, color, 3.0)
	_dot(room.player.ground, Color.WHITE, 4.0)


func _dot(ground: Vector2, color: Color, size_px: float) -> void:
	var at := minimap.position + minimap.locate(ground)
	draw_rect(Rect2(at - Vector2.ONE * size_px * 0.5, Vector2.ONE * size_px), color)


func _write(at: Vector2, text: String, color: Color) -> void:
	draw_string(ThemeDB.fallback_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, color)
