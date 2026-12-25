class_name LinkView
extends ShopView
## 收押的夢，分架上和庫房兩頁。架上那頁先挑一顆輔助，再挑要接在哪一招。
## 選到夢再往下，可以收進庫房、歸還、打散。往上是招式，按哪個鍵就裝到哪個鍵；再往上就換頁。

signal linked
## 要歸還散客的夢，先問要哪一種碎屑。
signal returning(dream: DreamRecord)

const ICONS := preload("res://art/skills/icons.png")
const ICON := 24.0
## 烙印過的招式名。
const BRAND_INK := Color(1.0, 0.56, 0.5)
const SKILL_TALL := 96.0
const KEYS: Array[StringName] = [&"skill_2", &"skill_3", &"skill_4"]
const CELL := Vector2(92, 46)
const PER_ROW := 6
const PAGES: Array[String] = ["架上", "庫房"]
const STORE := 0
const RETURN := 1
const SCATTER := 2

## 0 是架上，1 是庫房。
var page := 0
## 選到這一頁第幾格。
var index := 0
## 正在挑要接哪一招。
var is_placing := false
## 觸發輔助的第二步：主技能挑好了，正在挑要放出哪一招。
var is_aiming := false
var main := &""
## 正在上面那排挑招式，要裝到按鍵。
var is_keying := false
## 選到第幾招。
var slot := 0
## 正在選要怎麼處置，和選到哪一個。
var is_acting := false
var act := STORE

## 這次打開架子，還回去的是哪幾個主線的夢。
var sent_back: Array[DreamRecord] = []

## 歸還和打散要按兩次。
var _is_sure := false
var _refusal := ""
## 滑鼠指著哪一格。
var _over := -1
var _flash := 0.0
## 扳機按著還沒放回去。
var _is_pulled := false


func _init() -> void:
	super()
	is_grid = true


func ask() -> void:
	slot = 0
	sent_back.clear()
	turn_to(1 if Story.kept().is_empty() and not Shelf.stored().is_empty() else 0)
	open()
	await closed


func turn_to(next: int) -> void:
	page = next
	index = 0
	_over = -1
	_stop_placing()
	is_keying = false
	_leave_acts()


func _stop_placing() -> void:
	is_placing = false
	is_aiming = false


func dreams() -> Array[DreamRecord]:
	return Story.kept() if page == 0 else Shelf.stored()


## 選到的夢，這一頁是空的就沒有。
func picked() -> DreamRecord:
	var all := dreams()
	return all[index] if index < all.size() else null


func _leave_acts() -> void:
	is_acting = false
	act = STORE
	_is_sure = false
	_refusal = ""


func handle(event: InputEvent) -> bool:
	if _is_same_pull(event):
		return true
	if clock < 0.35:
		return true
	var motion := ShopView.hover_of(event)
	var mouse := event as InputEventMouseButton
	var way := ShopView.way_of(event)
	if mouse != null and mouse.pressed and not is_placing and _skill_at(mouse.position) >= 0:
		# 滑鼠點在哪一招就是哪一招，不管剛才用鍵盤選到哪。
		_leave_acts()
		is_keying = true
		slot = _skill_at(mouse.position)
	if is_keying and _press_key(event):
		return true
	if way != Vector2.ZERO:
		steer(way)
	elif motion != null:
		_hover(motion.position)
	elif ShopView.is_cancel(event):
		if is_aiming:
			# 只退一步，回去挑主技能。
			is_aiming = false
			slot = Links.skills().find(main)
		elif is_placing or is_acting:
			_stop_placing()
			_leave_acts()
		else:
			close(0)
	elif ShopView.is_confirm(event):
		if mouse == null:
			_confirm()
		elif not mouse.double_click:
			_click(mouse.position)
	return true


## 扳機每動一點就算按一次。要放回去再按，才算下一次，不然放開途中會裝錯。
func _is_same_pull(event: InputEvent) -> bool:
	var stick := event as InputEventJoypadMotion
	if stick == null or stick.axis != JOY_AXIS_TRIGGER_RIGHT:
		return false
	var was := _is_pulled
	_is_pulled = stick.axis_value > (0.15 if was else 0.3)
	return was


## 選到一招的時候，按右鍵、Q、E 就裝到那一格。
func _press_key(event: InputEvent) -> bool:
	var mouse := event as InputEventMouseButton
	if mouse != null and _skill_at(mouse.position) < 0:
		return false
	for key: int in KEYS.size():
		if event.is_action_pressed(KEYS[key]) and not event.is_echo():
			var id := Links.skills()[slot]
			if id == Story.LANTERN:
				_refusal = "提燈揮打固定在%s" % _key_name(-1)
			elif Story.equipped[key] != id:
				Links.equip(id, key)
				_flash = 1.0
				linked.emit()
			return true
	return false


## 按鍵的名字，-1 是揮打那格。
static func _key_name(key: int) -> String:
	return (TdHud.PAD_KEYS if InputSetup.using_pad else TdHud.KEYS)[key + 1]


func steer(way: Vector2) -> void:
	_is_sure = false
	_refusal = ""
	if is_keying:
		if way.y < -0.5:
			turn_to(1 - page)
		elif way.y > 0.5:
			is_keying = false
		else:
			slot = clampi(slot + roundi(way.x), 0, Links.skills().size() - 1)
		return
	if is_placing:
		slot = clampi(slot + roundi(way.x), 0, Links.skills().size() - 1)
		return
	if is_acting:
		if way.y < -0.5:
			_leave_acts()
		else:
			act = clampi(act + roundi(way.x), STORE, SCATTER)
		return
	var next := index + roundi(way.x) + roundi(way.y) * PER_ROW
	if next < 0 and way.y < -0.5 and page == 0:
		is_keying = true
		slot = mini(index, Links.skills().size() - 1)
	elif next < 0 and way.y < -0.5:
		turn_to(0)
	elif next >= 0 and next < dreams().size():
		index = next
	elif way.y > 0.5 and index / PER_ROW < (dreams().size() - 1) / PER_ROW:
		# 下面那排沒放滿，正下方是空的，就停在那排最後一個。
		index = dreams().size() - 1
	elif way.y > 0.5 and picked() != null:
		is_acting = true


func _hover(point: Vector2) -> void:
	if is_placing:
		var over := _skill_at(point)
		slot = over if over >= 0 else slot
	elif _act_at(point) >= 0 and picked() != null:
		_choose_act(_act_at(point))
	elif _skill_at(point) >= 0:
		_leave_acts()
		is_keying = true
		slot = _skill_at(point)
	# 滑過別的夢只亮框，點下去才算選。不然往下移到「打散」的路上，選到的夢會被換掉。
	_over = _cell_at(point)


func _choose_act(next: int) -> void:
	if not is_acting or next != act:
		_is_sure = false
		_refusal = ""
	is_acting = true
	act = next


func _choose_cell(next: int) -> void:
	index = next
	is_keying = false
	_leave_acts()


## 點在哪就選哪。挑招式的時候點別顆輔助，就換成那顆。
func _click(point: Vector2) -> void:
	for tab: int in PAGES.size():
		if _tab_box(tab).has_point(point):
			turn_to(tab)
			return
	if _act_at(point) >= 0 and picked() != null:
		_stop_placing()
		_choose_act(_act_at(point))
		_confirm()
	elif _cell_at(point) >= 0:
		_choose_cell(_cell_at(point))
		_stop_placing()
		# 庫房裡的夢點一下只是選，才不會連點就拿上來。
		if page == 0:
			_confirm()
	elif is_placing and _skill_at(point) >= 0:
		slot = _skill_at(point)
		_confirm()


func _confirm() -> void:
	var dream := picked()
	if dream == null or is_keying:
		return
	if is_acting:
		_do_act(dream)
	elif page == 1 or Links.find(dream.gift) == null:
		is_acting = true
	elif not is_placing:
		is_placing = true
		slot = maxi(Links.skills().find(dream.linked), 0)
	elif _needs_aim(dream):
		main = Links.skills()[slot]
		is_aiming = true
		slot = Links.skills().find(Links.targets_of(dream, main)[0])
	elif _place(dream):
		_stop_placing()
		_flash = 1.0
		linked.emit()


## 觸發輔助挑完主技能，還要再挑一招。已經接在這招的就直接拆。
func _needs_aim(dream: DreamRecord) -> bool:
	var skill := Links.skills()[slot]
	if is_aiming or not Links.is_trigger(dream) or dream.linked == skill:
		return false
	return Links.refusal(dream, skill) == ""


func _place(dream: DreamRecord) -> bool:
	var skill := Links.skills()[slot]
	return Links.toggle(dream, main, skill) if is_aiming else Links.toggle(dream, skill)


func _do_act(dream: DreamRecord) -> void:
	if act == STORE:
		_refusal = Shelf.store(dream) if page == 0 else Shelf.lift(dream)
		if _refusal != "":
			return
	elif not _is_sure:
		_is_sure = true
		return
	elif act == RETURN and dream.is_main:
		# 東西早就從牆上拿走的話，門口不會再多出一件。
		if not Gear.owns(Gear.find_base(Commission.legend_of(dream.client_id))):
			sent_back.append(dream)
		Shelf.give_back(dream)
	elif act == RETURN:
		# 要哪一種碎屑由另一個畫面問，選好再回來。
		_is_sure = false
		returning.emit(dream)
		return
	else:
		Shelf.scatter(dream)
	settle_down()


## 有夢離開之後，選擇停在還有夢的那一格。
func settle_down() -> void:
	index = clampi(index, 0, maxi(dreams().size() - 1, 0))
	_leave_acts()
	linked.emit()


func _process(delta: float) -> void:
	super(delta)
	_flash = maxf(_flash - delta * 2.5, 0.0)


func _skill_box(card: int) -> Rect2:
	# 招式越多越窄，一排放得下。
	var step := minf(120.0, 596.0 / Links.skills().size())
	return Rect2(24.0 + card * step, 58, step - 8.0, SKILL_TALL)


func _cell_box(cell: int) -> Rect2:
	var spot := Vector2(cell % PER_ROW * 100.0, floorf(cell / float(PER_ROW)) * 53.0)
	return Rect2(Vector2(24, 170 if page == 0 else 58) + spot, CELL)


func _tab_box(tab: int) -> Rect2:
	return Rect2(424.0 + tab * 98.0, 22, 94, 22)


func _act_box(card: int) -> Rect2:
	return Rect2(24.0 + card * 200.0, 278, 192, 24)


func _skill_at(point: Vector2) -> int:
	for card: int in Links.skills().size() if page == 0 else 0:
		if _skill_box(card).has_point(point):
			return card
	return -1


func _cell_at(point: Vector2) -> int:
	for cell: int in dreams().size():
		if _cell_box(cell).has_point(point):
			return cell
	return -1


func _act_at(point: Vector2) -> int:
	# 挑按鍵的時候沒有選著哪個夢，不能處置。
	for card: int in 0 if is_keying else SCATTER + 1:
		if _act_box(card).has_point(point):
			return card
	return -1


func _draw() -> void:
	var fade := minf(clock * 2.6, 1.0)
	draw_rect(Rect2(0, 0, 640, 360), Color(0.035, 0.02, 0.055, 0.94 * fade))
	write(Vector2(24, 38), PAGES[page], 20, Color(CREAM, fade), serif())
	var rule := "上排把招式裝到按鍵，下排接輔助，一招最多 %d 顆。" % Links.MOST
	if page == 1:
		rule = "放在這裡不會生效，隨時能拿回架上。"
	write(Vector2(76, 38), rule, 11, Color(CREAM, 0.7 * fade))
	var counts := [Story.kept().size(), Story.SHELF_SIZE, Shelf.stored().size(), Shelf.ROOM]
	for tab: int in PAGES.size():
		var is_here := tab == page
		var box := _tab_box(tab)
		var tint := Color(GOLD if is_here else CREAM, (1.0 if is_here else 0.5) * fade)
		draw_rect(box, Color(tint, tint.a * 0.6), false, 1.0)
		var words := "%s　%d／%d" % [PAGES[tab], counts[tab * 2], counts[tab * 2 + 1]]
		write_center(Rect2(box.position + Vector2(0, 15), box.size), words, 11, tint)
	for card: int in Links.skills().size() if page == 0 else 0:
		_draw_skill(card, fade)
	for cell: int in Story.SHELF_SIZE if page == 0 else Shelf.ROOM:
		_draw_cell(cell, fade)
	if picked() != null and not is_keying:
		for card: int in SCATTER + 1:
			_draw_act(card, fade)
	_draw_words(fade)


func _draw_act(card: int, fade: float) -> void:
	var titles: Array[String] = ["收進庫房" if page == 0 else "放上架子", "歸還", "打散"]
	var gains: Array[String] = [
		"", "　拿到 %s" % Shelf.gift_of(picked()), "　拿到 %d 個碎屑" % Shelf.dust_of(picked())
	]
	var box := _act_box(card)
	var is_here := is_acting and card == act
	var light := (1.0 if is_here else 0.6) * fade
	draw_rect(box, Color(0.10, 0.07, 0.13, 0.95 * fade))
	draw_rect(box, Color(GOLD if is_here else CREAM, light if is_here else light * 0.4), false,
		2.0 if is_here else 1.0)
	var line := Rect2(box.position + Vector2(0, 16), box.size)
	write_center(line, titles[card] + gains[card], 11, Color(CREAM, light))


func _draw_skill(card: int, fade: float) -> void:
	var id := Links.skills()[card]
	var data := Links.skill_of(id)
	var box := _skill_box(card)
	var is_picked := (is_placing or is_keying) and card == slot
	var key := -1 if data == null else Story.equipped.find(id)
	var light := (1.0 if is_picked else 0.75) * fade
	if is_aiming and id != main and id not in Links.targets_of(picked(), main):
		light *= 0.45
	draw_rect(box, Color(0.10, 0.07, 0.13, 0.95 * fade))
	if card == slot:
		draw_rect(box, Color(GOLD, 0.35 * _flash))
	draw_rect(box, Color(GOLD, light) if is_picked else Color(CREAM, 0.25 * fade), false, 1.5)
	var source := Rect2((0 if data == null else data.icon) * ICON, 0, ICON, ICON)
	var icon := Rect2(box.position + Vector2(6, 6), Vector2.ONE * ICON)
	draw_texture_rect_region(ICONS, icon, source, Color(1, 1, 1, light))
	# 裝在哪個按鍵。沒裝上的進夢不會有。
	var caller := Links.aimed_by(id)
	var is_on := data == null or key >= 0 or caller != null
	var where := "自動" if caller != null else (_key_name(key) if is_on else "沒裝")
	write(box.position + Vector2(35, 22), where, 11, Color(GOLD if is_on else CREAM, light))
	var ink := BRAND_INK if id in Shelf.branded() else CREAM
	write(box.position + Vector2(6, 43), Links.title_of(id), 11, Color(ink, light), serif())
	var gems := Links.on(id)
	for index_now: int in Links.MOST:
		var at := box.position + Vector2(13, 59 + index_now * 22)
		if index_now >= gems.size():
			draw_arc(at, 6.0, 0.0, TAU, 20, Color(CREAM, 0.3 * fade), 1.0, true)
			continue
		var support := Links.find(gems[index_now].gift)
		_draw_gem(at, support.tint, light)
		write(at + Vector2(10, 4), support.title, 10, Color(CREAM, light))


func _draw_gem(at: Vector2, tint: Color, light: float) -> void:
	draw_circle(at, 9.0, Color(tint, 0.18 * light))
	draw_circle(at, 6.0, Color(tint, light))
	draw_circle(at + Vector2(-2, -2), 1.8, Color(1, 1, 1, 0.75 * light))


func _draw_cell(cell: int, fade: float) -> void:
	var box := _cell_box(cell)
	var kept := dreams()
	draw_rect(box, Color(0.10, 0.07, 0.13, 0.95 * fade))
	if cell >= kept.size():
		draw_rect(box, Color(CREAM, 0.1 * fade), false, 1.0)
		return
	var record := kept[cell]
	var is_picked := cell == index and not is_keying
	var light := (1.0 if is_picked else 0.75) * fade
	var edge := Color(CREAM, (0.6 if cell == _over else 0.25) * fade)
	if is_picked:
		edge = Color(GOLD, light)
	draw_rect(box, edge, false, 1.0 + float(is_picked))
	var support := Links.find(record.gift)
	var tint := Color(0.93, 0.36, 0.42) if support == null else support.tint
	_draw_gem(box.position + Vector2(13, 15), tint, light)
	var title := _title_of(record)
	write(box.position + Vector2(26, 19), title, 11, Color(CREAM, light))
	var below := "%s的夢" % record.client
	if record.linked != &"":
		below = "接在" + Links.title_of(record.linked)
	if record.aims != &"":
		below = "%s→%s" % [_short(record.linked), _short(record.aims)]
	if Shelf.nights_left(record) == 0:
		below = "烙印・" + Links.skill_of(Links.taught(record.client_id, record.gift)).brand_title
	var ink := Color(GOLD if record.linked != &"" else CREAM, 0.8 * light)
	write(box.position + Vector2(8, 38), below, 9, ink)


## 四個字的招式名取前兩個字，一格放得下兩招。
static func _short(id: StringName) -> String:
	return Links.title_of(id).left(2)


static func _title_of(record: DreamRecord) -> String:
	var support := Links.find(record.gift)
	if support != null:
		return support.title
	return Links.title_of(Links.taught(record.client_id, record.gift))


## 選到的東西是什麼，或按下去會發生什麼。只說後果，不說好壞。
func words() -> String:
	if is_keying:
		return _key_words()
	var record := picked()
	if record == null:
		return "架上沒有夢。" if page == 0 else "庫房是空的。"
	if is_acting:
		return _act_words(record)
	if is_aiming:
		return "「%s」達成條件時，要自己放哪一招？" % Links.title_of(main)
	var support := Links.find(record.gift)
	if support != null:
		return "%s的夢　%s" % [record.client, support.summary]
	var how := "往上選到它，裝到按鍵。" if page == 0 else "先放上架子，才裝得到按鍵。"
	var said := "%s的夢　技能「%s」。%s" % [record.client, _title_of(record), how]
	var left := Shelf.nights_left(record)
	if left > 0:
		said += "再 %d 晚就烙印。" % left
	elif left == 0:
		var data := Links.skill_of(Links.taught(record.client_id, record.gift))
		said = "「%s・%s」　%s%s" % [data.title, data.brand_title, data.brand_summary, how]
	return said


func _act_words(record: DreamRecord) -> String:
	if act == STORE:
		return "收進庫房就不生效，接著的會拆下來。" if page == 0 else "放上架子就會生效。"
	var after := "%s的夢會永遠不見，換成 %d 個碎屑。" % [record.client, Shelf.dust_of(record)]
	var is_taken := record.is_main
	is_taken = is_taken and Gear.owns(Gear.find_base(Commission.legend_of(record.client_id)))
	if act == RETURN and is_taken:
		after = "夢還給%s，東西你已經拿走了。" % record.client
	elif act == RETURN:
		after = "夢還給%s，你拿到 %s。" % [record.client, Shelf.gift_of(record)]
	if Links.taught(record.client_id, record.gift) != &"":
		after += "技能「%s」也會不見。" % _title_of(record)
	if record.is_main and act == SCATTER and not is_taken:
		after += "%s留在鋪子裡。" % Commission.thing_of(record.client_id)
	return after


func _key_words() -> String:
	var data := Links.skill_of(Links.skills()[slot])
	if data == null:
		return "普通的揮打，一直都在。"
	var caller := Links.aimed_by(data.id)
	if caller != null:
		return "由「%s」自動放。裝上按鍵的話，那顆會拆下來。" % _title_of(caller)
	return data.summary + (data.brand_summary if data.id in Shelf.branded() else "")


func _hint() -> String:
	var up := "上推" if InputSetup.using_pad else "W"
	var is_row := is_placing or is_acting
	var move := "左搖桿" if InputSetup.using_pad else ("A／D" if is_row else "WASD")
	var parts: Array[String] = [move + "　選擇"]
	var record := picked()
	if _refusal != "":
		return _refusal
	if is_keying:
		var keys := range(KEYS.size()).map(_key_name)
		parts.append("按 %s　裝到那一格" % "、".join(keys))
		parts.append("%s　看%s" % [up, PAGES[1 - page]])
	elif is_acting:
		var press := "再按一次 %s，就真的%s" % [confirm_name(), "歸還" if act == RETURN else "打散"]
		if _is_sure:
			return press + "　　%s　不要" % cancel_name()
		parts.append("%s　確定" % confirm_name())
	elif is_aiming:
		var can_aim := Links.skills()[slot] in Links.targets_of(record, main)
		parts.append("%s　就放這招" % confirm_name() if can_aim else "這招不能被觸發")
	elif is_placing:
		var skill := Links.skills()[slot]
		var reason := Links.refusal(record, skill)
		if record.linked == skill:
			parts.append("%s　拆下來" % confirm_name())
		else:
			parts.append("%s　接上去" % confirm_name() if reason == "" else reason)
	else:
		if record != null and page == 0 and Links.find(record.gift) != null:
			parts.append("%s　接到招式" % confirm_name())
		if record != null:
			parts.append("往下　處置")
		if index < PER_ROW:
			parts.append("%s　%s" % [up, "換按鍵" if page == 0 else "看架上"])
	var back := "放回去" if is_placing or is_acting else "離開"
	parts.append("%s　%s" % [cancel_name(), "上一步" if is_aiming else back])
	return "　　".join(parts)


func _draw_words(fade: float) -> void:
	write_center(Rect2(0, 324, 640, 20), words(), 11, Color(CREAM, 0.9 * fade))
	write_center(Rect2(0, 346, 640, 20), _hint(), 12, Color(GOLD, fade))
