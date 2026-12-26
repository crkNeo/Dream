class_name LateCheck
extends ShelfCheck
## 第六晚到結局：花店不簽票、三位要簽的、看那一晚、簽不簽名、門口那段路、兩個結局。

const SIDES: Array[Commission.Verdict] = [
	Commission.Verdict.STRUCK, Commission.Verdict.SPARED,
]


func all() -> void:
	var bad := _bad_breaks()
	run._check("對話換行不把標點放在行首，三行內寫完", bad == "", bad)
	_check_lines()
	await _check_shots()
	await _check_visits()
	for side: Commission.Verdict in SIDES:
		await _check_mara(side)
	_check_terrain()
	_check_tape()
	await _check_again()
	await _check_signed()
	await _check_former()
	await _check_sign()
	await _check_road()
	await _check_clock()
	for kind: StringName in [&"home", &"keeper"]:
		await _check_ending(kind)


## 直接跳到第幾晚。前面的人都做完了，照 fates 填，沒寫的是清除。
func _jump(night: int, fates: Dictionary[StringName, DreamRecord.Fate] = {}) -> void:
	_begin()
	Story.night = night
	Story.visited_night = night
	for index: int in night - 1:
		var who: StringName = Commission.MAINS.keys()[index]
		var fate: DreamRecord.Fate = fates.get(who, DreamRecord.Fate.CLEARED)
		_keep(&"", who, index + 1).fate = fate


func _enter_shop() -> Shop:
	await run._open_shop()
	var shop := run._shop
	await run._until(func() -> bool: return not shop.is_busy)
	return shop


## 演出快轉：一格一格推，直到成立或超過秒數。
func _push(node: Object, is_done: Callable, most := 120.0) -> bool:
	for index: int in int(most * 60.0):
		if is_done.call():
			return true
		node.call(&"advance", 1.0 / 60.0)
	return false


## 過場大圖：讓引擎自己跑。蓋滿才切成清楚的，走了要自己消失、把解析度還回來。
func _check_shots() -> void:
	var was_crisp := run.get_window().content_scale_mode != Window.CONTENT_SCALE_MODE_VIEWPORT
	Story.set_crisp(false)
	var shots: Array[StoryShot] = []
	for title: StringName in StoryShot.CAMERAS:
		shots.append(StoryShot.play(run, title))
	await run.get_tree().create_timer(StoryShot.FADE + 0.4).timeout
	var is_right := run.get_window().content_scale_mode == Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	for shot: StoryShot in shots:
		is_right = is_right and shot.modulate.a > 0.99
		shot.leave()
	await run.get_tree().create_timer(StoryShot.FADE + 0.4).timeout
	is_right = is_right and shots.all(func(one: Variant) -> bool: return not is_instance_valid(one))
	is_right = is_right and run.get_window().content_scale_mode == Window.CONTENT_SCALE_MODE_VIEWPORT
	Story.set_crisp(was_crisp)
	run._check("六張過場大圖會出現、會自己走，解析度還回來", is_right, "%d 張" % shots.size())


func _check_lines() -> void:
	var longest := 0
	var is_right := true
	for scene: Array in LateLines.all_scenes() + EndLines.all_scenes():
		var total := 0
		for line: StoryLines.Line in scene:
			total += line.text.length()
			is_right = is_right and line.text != ""
		longest = maxi(longest, total)
	for who: StringName in Commission.MAINS:
		if LateLines.has(who):
			is_right = is_right and not LateLines.first(who).is_empty()
	run._check("第六晚以後每段對話也不超過 80 字", is_right and longest <= 80, "最長 %d 字" % longest)


## 第五到八晚，前面的人一人回來一次，走了今晚的主線才進門。
func _check_visits() -> void:
	var is_right := true
	var came: Array[StringName] = []
	var wanted: Array[StringName] = [&"paul", &"theo", &"grace", &"walt"]
	for index: int in wanted.size():
		var night := 5 + index
		_jump(night)
		Story.visited_night = night - 1
		var shop := await _enter_shop()
		came.append(shop.guest_id)
		for fate: int in 3:
			is_right = is_right and not LateLines.visit(
				wanted[index], fate as DreamRecord.Fate, false).is_empty()
		await shop.interact(&"guest")
		await run._until(func() -> bool: return not shop.is_busy)
		is_right = is_right and Story.visited_night == night
		is_right = is_right and shop.guest_id == Commission.due().client_id
	run._check("第五到八晚，前面的人各回來一次", is_right and came == wanted, str(came))


## Mara 不簽票：罐子在架上，打開就入夢，她一直站著。打下去是不還，放下燈是還她。
func _check_mara(side: Commission.Verdict) -> void:
	_jump(6)
	var shop := await _enter_shop()
	var is_right := shop.guest_id == &"mara"
	await shop.interact(&"guest")
	is_right = is_right and Story.job == null and not shop.ticket.visible
	await shop.interact(&"shelf")
	is_right = is_right and Story.job != null and Story.job.client_id == &"mara"
	is_right = is_right and shop.portal.is_open() and shop.guest.action != "sleep"
	is_right = is_right and Story.job.place == &"flower"
	Story.job.verdict = side
	Story.finish_dream(0)
	shop = await _enter_shop()
	var was_asked := false
	for index: int in 600:
		was_asked = was_asked or shop.choice.visible
		if Story.night == 7 and not shop.is_busy:
			break
		await run._frames(1)
	var is_back := side == Commission.Verdict.SPARED
	var fate := DreamRecord.Fate.RETURNED if is_back else DreamRecord.Fate.KEPT
	is_right = is_right and not was_asked and Story.fate_of(&"mara") == fate
	is_right = is_right and Story.night == 7 and shop.guest_id == &"grace"
	is_right = is_right and Story.kept().is_empty() and Shelf.stored().is_empty()
	is_right = is_right and _owned().has(Gear.find_legend(&"lavender", is_back).id)
	run._check("Mara %s：不簽票、不問去留、不佔架子" % ["沒有還她", "還她"][int(is_back)], is_right,
		"第 %d 晚 %s" % [Story.night, _owned()])


## 第七、八晚：照舊簽票、選去留，技能和傳奇各給各的。
## 每次進夢都換一張，四種地形不會連續兩次一樣。
func _check_terrain() -> void:
	var last := 0
	var is_right := true
	var seen: Dictionary[int, bool] = {}
	for index: int in 200:
		var next := TdStory.next_terrain(last)
		is_right = is_right and next % 4 != last % 4
		seen[next] = true
		last = next
	run._check("每次進夢都換一種地形", is_right and seen.size() > 195, "%d 種" % seen.size())


func _check_signed() -> void:
	for who: StringName in [&"oscar", &"lena"]:
		for fate: int in 3:
			var night := Commission.MAINS.keys().find(who) + 1
			_jump(night)
			var shop := await _enter_shop()
			shop.ticket.instant_answer = 0
			await shop.interact(&"guest")
			var is_right := Story.job != null and Story.job.client_id == who
			is_right = is_right and shop.guest.action == "sleep"
			var is_back := fate == DreamRecord.Fate.RETURNED
			Story.job.verdict = SIDES[int(is_back)]
			Story.finish_dream(0)
			shop = await _enter_shop() if is_back else await _open_choice()
			if not is_back:
				shop.choice.close(fate)
			await run._until(func() -> bool: return Story.night == night + 1 and not shop.is_busy)
			is_right = is_right and Story.fate_of(who) == fate and Story.night == night + 1
			var legend := Gear.find_legend(Commission.legend_of(who), is_back)
			is_right = is_right and _owned().has(legend.id)
			var is_kept := fate == DreamRecord.Fate.KEPT
			is_right = is_right and Links.has_skill(Commission.skill_of(who)) == is_kept
			run._check("%s %s：第 %d 晚走得完" % [
				Commission.PLANS[who][0], DawnView.FATES[fate], night], is_right, str(_owned()))


func _open_choice() -> Shop:
	await run._open_shop()
	var shop := run._shop
	await run._until(func() -> bool: return shop.choice.visible)
	return shop


## 第九晚：前任掌櫃走了，拿起紅鞋，去看那一晚。中途離開，回來還是從鞋子開始。
func _check_former() -> void:
	for side: Commission.Verdict in SIDES:
		_jump(9)
		var shop := await _enter_shop()
		shop.ticket.instant_answer = 0
		await shop.interact(&"guest")
		var is_right := Story.job != null and Story.job.client_id == &"former"
		Story.job.verdict = side
		Story.finish_dream(0)
		run._went = ""
		await run._open_shop()
		await run._until(func() -> bool: return run._went == Story.WARD)
		is_right = is_right and run._went == Story.WARD and Story.phase == Story.Phase.MEMORY
		is_right = is_right and Story.night == 9
		run._went = ""
		await run._open_shop()
		await run._until(func() -> bool: return run._went == Story.WARD)
		is_right = is_right and run._went == Story.WARD
		run._check("前任掌櫃%s：接著去看那一晚" % ["忘了", "記得"][int(side == SIDES[1])], is_right)
	run._close()
	var show := (load(Story.WARD) as PackedScene).instantiate() as TdWard
	show.is_scripted = true
	run.add_child(show)
	show.set_physics_process(false)
	run._went = ""
	var is_done := false
	for index: int in 60 * 90:
		show.way = Vector2.RIGHT
		if index % 20 == 0:
			show.press()
		show._physics_process(1.0 / 60.0)
		if show.stage == TdWard.Stage.DONE:
			is_done = true
			break
	await run._until(func() -> bool: return run._went != "")
	run._check("那一晚一直按也走得完，看完回鋪子", is_done and run._went == Story.SHOP
		and Story.phase == Story.Phase.SIGNING, "停在第 %d 段" % show.stage)
	run.remove_child(show)
	show.queue_free()
	Feel.reset()


## 簽名：再當一次那隻王，回來一樣可以不簽，進度都在。
func _check_sign() -> void:
	_jump(9)
	_keep(&"", &"former", 9).fate = DreamRecord.Fate.RETURNED
	Story.last_record = null
	Story.phase = Story.Phase.SIGNING
	Story.money = 777
	run._went = ""
	run._close()
	run._shop = (load(Story.SHOP) as PackedScene).instantiate() as Shop
	run._shop.pen.instant_answer = 1
	run.add_child(run._shop)
	await run._until(func() -> bool: return run._went == Story.OVERTURE)
	var is_right := run._went == Story.OVERTURE and Story.ending == &"again"
	run._went = ""
	EndingShow.finish(Story.Phase.SIGNING)
	is_right = is_right and "again" in Story.endings and Story.phase == Story.Phase.SIGNING
	is_right = is_right and Story.money == 777 and Story.night == 9 and Story.records.size() == 9
	var shop := await _enter_shop()
	is_right = is_right and Story.night == 10 and Story.phase == Story.Phase.FREE
	is_right = is_right and shop.guest_id == &"brother"
	run._check("簽了會再當一次那隻王，進度都還在；放下筆就到第十晚", is_right, "%s 第 %d 晚 %s %d 元 %d 位" % [
		Story.endings, Story.night, shop.guest_id, Story.money, Story.records.size()])


## 門口那段路：沒有敵人。放下燈的人站在路上，收押的只亮著燈，清除的一片黑。
func _check_road() -> void:
	_jump(10, {
		&"ines": DreamRecord.Fate.RETURNED, &"theo": DreamRecord.Fate.KEPT,
		&"walt": DreamRecord.Fate.RETURNED, &"mara": DreamRecord.Fate.KEPT,
	})
	(Story.records[4] as DreamRecord).is_left = true
	var shop := await _enter_shop()
	var is_right := shop.guest_id == &"brother"
	await shop.interact(&"guest")
	is_right = is_right and Story.job != null and Story.job.client_id == &"brother"
	is_right = is_right and not shop.ticket.visible and shop.guest.action == "sleep"
	await run._open_dream()
	var room := run._room
	var home := _home_of(room)
	home.set_physics_process(false)
	home.advance(0.02)
	is_right = is_right and home.people.keys() == [&"ines"] and room.exit_marker.is_open
	await run._frames(2)
	is_right = is_right and room.enemies().is_empty()
	room.player.place(home.people[&"ines"].ground + Vector2(30, 0))
	home.advance(0.02)
	is_right = is_right and room.story.subtitle == EndLines.WAITING[&"ines"]
	run._check("門口那段路：放下燈的才站在那裡，沒有敵人", is_right, str(home.people.keys()))


func _home_of(room: TdRoom) -> TdHome:
	return room.story.get_children().filter(
		func(node: Node) -> bool: return node is TdHome)[0] as TdHome


## 進門那片白光要散掉。用真的畫面看，介面停止重畫就會一直留著。
func _check_veil(home: TdHome) -> void:
	home.advance(0.02)
	await run.get_tree().create_timer(1.2).timeout
	await RenderingServer.frame_post_draw
	var image := run.get_viewport().get_texture().get_image()
	image.resize(8, 8, Image.INTERPOLATE_LANCZOS)
	var bright := 0.0
	for index: int in 64:
		bright += image.get_pixel(index % 8, index / 8).get_luminance() / 64.0
	run._check("第十晚的 23:50 看得到屋子，沒有被白光蓋住，台詞也沒有在看不到的時候說掉",
		bright < 0.5 and home.room.story.subtitle_left <= 0.0, "亮度 %.2f" % bright)


## 23:50 停住，按住那天晚上的秒數才往下走；放開會停在那裡，不會倒退。
func _check_clock() -> void:
	for side: int in 2:
		_jump(10)
		Story.held = 31.5
		Story.job = Commission.main(&"brother")
		Story.phase = Story.Phase.SLEEPING
		await run._open_dream()
		var room := run._room
		var home := _home_of(room)
		home.is_scripted = true
		home.set_physics_process(false)
		await room.story.pass_door()
		if side == 0:
			await _check_veil(home)
		home.advance(0.02)
		var is_right := home.stage == TdHome.Stage.CLOCK and not room.boss.visible
		_push(home, func() -> bool: return false, 3.0)
		is_right = is_right and home.held == 0.0
		home.is_held = true
		_push(home, func() -> bool: return false, 10.0)
		var half := home.held
		home.is_held = false
		_push(home, func() -> bool: return false, 2.0)
		is_right = is_right and half > 9.0 and home.held == half
		home.is_held = true
		is_right = is_right and _push(home, func() -> bool: return home.stage == TdHome.Stage.FIGHT)
		is_right = is_right and is_equal_approx(home.held, 31.5) and room.boss.visible
		is_right = is_right and room.director == null
		run._went = ""
		run._fell(room.boss)
		await run._pick_side(side as TdVerdict.Side)
		await run._until(func() -> bool: return run._went != "")
		var kind: StringName = [&"keeper", &"home"][side]
		is_right = is_right and run._went == Story.ENDING and Story.ending == kind
		run._check("第十晚%s：電話響多久就按多久，最後走到結局" % ["打下去", "放下燈"][side],
			is_right, "%.1f 秒 %s" % [home.held, Story.ending])


## 結局看完回到第十晚開門前，什麼都沒少，看過的會記下來。
func _check_ending(kind: StringName) -> void:
	_jump(10)
	Story.ending = kind
	Story.money = 555
	run._close()
	run._went = ""
	var show := (load(Story.ENDING) as PackedScene).instantiate() as EndingShow
	run.add_child(show)
	show.set_process(false)
	for index: int in 60 * 200:
		if index % 30 == 0:
			show.press()
		show._process(1.0 / 60.0)
		if show.stage == EndingShow.Stage.DONE:
			break
	var placed := show.placed
	var is_right := placed == 8 and run._went == Story.SHOP
	is_right = is_right and String(kind) in Story.endings and Story.ending == &""
	is_right = is_right and Story.night == 10 and Story.money == 555 and Story.records.size() == 9
	run.remove_child(show)
	show.queue_free()
	var shop := await _enter_shop()
	is_right = is_right and shop.guest_id == &"brother" and Story.phase == Story.Phase.FREE
	run._check("結局「%s」看得完，回來還在第十晚開門前" % kind, is_right,
		"放了 %d 件 %s %d" % [placed, shop.guest_id, Story.phase])


## 第九晚重播第一晚的打法：那天的場地有沒有翻面，播出來都要一樣；說話途中關掉，回來是同一晚。
func _check_tape() -> void:
	var tape := TdTape.new()
	var beat := TdTape.Beat.new()
	beat.ground = Vector2(130, 90)
	beat.aim = Vector2(1, 0)
	tape.beats.append(beat)
	var same := TdTape.unpack(tape.pack(Vector2(100, 100)), Vector2.ZERO)[0]
	var turned := TdTape.unpack(tape.pack(Vector2(100, 100), true), Vector2.ZERO)[0]
	var is_right := same.ground == Vector2(30, -10) and turned.ground == Vector2(-10, 30)
	is_right = is_right and turned.aim.distance_to(Vector2(same.aim.y, same.aim.x)) < 0.01
	_jump(9)
	Story.job = Commission.main(&"former")
	Story.settle(DreamRecord.Fate.CLEARED)
	is_right = is_right and Story.phase == Story.Phase.MEMORY
	run._check("翻面打的紀錄會翻回來；前任掌櫃一結算就記得還沒看完", is_right)


## 第十晚打輸了再進去，不用重走一遍、重按一次。
func _check_again() -> void:
	_jump(10)
	Story.job = Commission.main(&"brother")
	Story.job.is_home = true
	Story.phase = Story.Phase.SLEEPING
	await run._open_dream()
	var room := run._room
	var home := _home_of(room)
	home.set_physics_process(false)
	home.advance(0.02)
	var is_right := room.is_arena and home.stage == TdHome.Stage.FIGHT and room.director == null
	is_right = is_right and room.boss.visible and room.boss.stopped.get_connections().size() > 0
	run._check("第十晚重打直接到王面前", is_right)


func _bad_breaks() -> String:
	var bad := ""
	for scene: Array in StoryLines.all_scenes():
		for said: StoryLines.Line in scene:
			var lines := TextParagraph.new()
			lines.width = TalkBox.BOX.size.x - 32.0
			lines.break_flags = HudArt.BREAKS
			lines.add_string(said.text, ThemeDB.fallback_font, 15)
			for index: int in lines.get_line_count():
				var first := said.text[lines.get_line_range(index).x]
				if index > 2 or (index > 0 and first in "，。、？！；：」』）…"):
					bad += said.text.left(12) + " "
	return bad
