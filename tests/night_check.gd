class_name NightCheck
extends ShelfCheck
## 第二晚起每位主線的整條流程，和還夢、電話這些每晚都會碰到的事。

## 流程一樣的主線：入夢第一句裡的字、地圖的名字、王的名字。
const LATER: Dictionary[StringName, Array] = {
	&"grace": ["公司", "沒有牆的辦公室", "念名單的人"],
	&"walt": ["發車", "開不完的末班車", "昨天的自己"],
}


func all() -> void:
	await _check_coat()
	for card: int in 3:
		await _check_paul(card as DreamRecord.Fate)
	for card: int in 3:
		await _check_theo(card as DreamRecord.Fate)
	for who: StringName in LATER:
		for card: int in 3:
			await _check_later(who, card as DreamRecord.Fate)
	await _check_last_bus()
	await _check_sent_back()
	await _check_rings()
	await _check_window()
	await _check_traces()


## 別人的外套：打中主角的那一下由倒戈的敵人擋，擋完就回神；沒有倒戈的就照樣受傷。
func _check_coat() -> void:
	_begin()
	Story.worn[1] = GearItem.create(Gear.find_base(&"coat"))
	Story.accept(Commission.main(&"theo"))
	await run._open_dream()
	var hero := run._room.player
	var is_right := hero.figure.texture.resource_path.ends_with("hero_coat.png")
	Story.worn[2] = GearItem.create(Gear.find_base(&"night_shoes"))
	is_right = is_right and Gear.look() == Gear.BOTH
	var foe: TdEnemy = run._room.enemies().filter(
		func(one: TdEnemy) -> bool: return not one.is_guard
	)[0]
	foe.add_charm(100.0)
	var hit := HitInfo.new()
	hit.amount = 10.0
	is_right = is_right and foe.is_charmed() and not hero.receive(hit, Vector2.RIGHT)
	foe._tick_charm(0.02)
	is_right = is_right and hero.health == hero.max_health and not foe.is_charmed()
	# 同一招的第二下還在保護時間裡，過了才會受傷。
	is_right = is_right and not hero.receive(hit, Vector2.RIGHT)
	hero._invulnerable_left = 0.0
	is_right = is_right and hero.receive(hit, Vector2.RIGHT) and hero.health < hero.max_health
	run._check("別人的外套：會換裝，倒戈的敵人替你擋一下就回神", is_right)


## 第二晚整條：Paul 等著、先接散客、回來再簽他的、三種去留、到第三晚。
func _check_paul(fate: DreamRecord.Fate) -> void:
	var title := "Paul %s" % DawnView.FATES[fate]
	_begin()
	Story.visited_night = 0
	_keep(&"", &"ines", 1)
	await run._open_shop()
	var shop := run._shop
	await run._until(func() -> bool: return not shop.is_busy)
	var is_right := shop.guest_id == &"ines"
	await shop.interact(&"guest")
	is_right = is_right and shop.guest_id == &"paul" and run.plain_count() == 3
	shop.ticket.instant_answer = -1
	await shop.interact(&"guest")
	is_right = is_right and Story.offered.client_id == &"paul" and not shop.portal.is_open()
	# 他站在櫃台前等，旁邊的東西都還碰得到。
	for spot: StringName in [&"board", &"ledger", &"phone", &"bench"]:
		shop.hero.place(shop.spots()[spot])
		is_right = is_right and shop._find_near() == spot
	shop.hero.place(Shop.BEHIND_COUNTER)
	run._check("%s：Ines 走了他才來，不簽也不擋路" % title, is_right)
	await shop.interact(&"board")
	is_right = Story.job != null and not Story.job.is_main and Story.offered != null
	await shop.interact(&"guest")
	is_right = is_right and Story.job != null and not Story.job.is_main
	Story.wake_up()
	await run._open_shop()
	shop = run._shop
	await run._until(func() -> bool: return not shop.is_busy)
	is_right = is_right and shop.guest_id == &"paul" and shop.guest.action != "sleep"
	Story.finish_dream(0)
	await run._open_shop()
	shop = run._shop
	await run._until(func() -> bool: return shop.choice.visible)
	is_right = is_right and shop.guest_id == &"paul"
	shop.choice.close(DreamRecord.Fate.CLEARED)
	await run._until(func() -> bool: return not shop.is_busy)
	is_right = is_right and shop.guest_id == &"paul" and Story.night == 2
	run._check("%s：先接散客單，他還在等" % title, is_right)
	await shop.interact(&"guest")
	is_right = Story.job.client_id == &"paul" and shop.guest.action == "sleep"
	is_right = is_right and Story.offered == null
	run._went = ""
	shop.interact(&"dream")
	await run._until(func() -> bool: return run._went == Story.DREAM)
	await run._open_dream()
	is_right = is_right and "走廊" in run._room.story.subtitle and run._room.job.tier == 2
	Story.finish_dream(0)
	await run._open_shop()
	shop = run._shop
	await run._until(func() -> bool: return shop.choice.visible)
	is_right = is_right and shop.guest_id == &"paul" and shop.guest.action == "sleep"
	var money := Story.money
	shop.choice.close(fate)
	await run._until(func() -> bool: return Story.night == 3 and not shop.is_busy)
	is_right = is_right and Story.fate_of(&"paul") == fate and shop.guest_id == &"ines"
	is_right = is_right and Commission.due().client_id == &"theo" and run.plain_count() == 3
	match fate:
		DreamRecord.Fate.CLEARED:
			is_right = is_right and Story.money == money + 138
			is_right = is_right and _owned().has(&"milk_tooth")
		DreamRecord.Fate.KEPT:
			is_right = is_right and Links.has_skill(&"teeth") and Links.has_skill(&"chase")
		DreamRecord.Fate.RETURNED:
			is_right = is_right and Story.bag[0].base.id == &"milk_tooth_gift"
	run._check("%s：簽票、入夢、決定去留，到第三晚" % title, is_right)
	if fate != DreamRecord.Fate.KEPT:
		return
	Links.equip(&"chase", 0)
	Links.equip(&"teeth", 2)
	Story.accept(Story.board[0])
	await run._open_dream()
	var names := run._room.player.skills.map(func(skill: Skill) -> StringName: return skill.data.id)
	run._check("收押兩個主線，貼背追擊和燈泡散射能一起帶", names == [&"chase", &"bell", &"teeth"])


## 第三晚：Ines 走了 Theo 才來。夢裡每 15 秒忘掉一招，5 秒後想起來；三種去留都到第四晚。
func _check_theo(fate: DreamRecord.Fate) -> void:
	var title := "Theo %s" % DawnView.FATES[fate]
	_begin()
	Story.night = 3
	Story.visited_night = 2
	_keep(&"", &"ines", 1)
	_keep(&"", &"paul", 2)
	await run._open_shop()
	var shop := run._shop
	await run._until(func() -> bool: return not shop.is_busy)
	var is_right := shop.guest_id == &"ines"
	await shop.interact(&"guest")
	is_right = is_right and shop.guest_id == &"theo"
	shop.ticket.instant_answer = 0
	await shop.interact(&"guest")
	is_right = is_right and Story.job != null and Story.job.client_id == &"theo"
	is_right = is_right and Story.job.tier == 3 and Story.job.place == &"notes"
	await run._open_dream()
	var room := run._room
	is_right = is_right and "爸" in room.story.subtitle and room.theme.title == "貼滿便條的家"
	if fate == DreamRecord.Fate.CLEARED:
		_check_forget(room)
	Story.finish_dream(0)
	await run._open_shop()
	shop = run._shop
	await run._until(func() -> bool: return shop.choice.visible)
	is_right = is_right and shop.guest_id == &"theo" and shop.guest.action == "sleep"
	await run._seconds(0.9)
	await run._shot("28_theo_%d" % fate)
	shop.choice.close(fate)
	await run._until(func() -> bool: return Story.night == 4 and not shop.is_busy)
	# Ines 的夢這時剛好押滿三晚，她會先來一趟，走了 Grace 才來。
	is_right = is_right and Story.fate_of(&"theo") == fate and shop.guest_id == &"ines"
	await shop.interact(&"guest")
	await run._until(func() -> bool: return not shop.is_busy)
	is_right = is_right and shop.guest_id == &"grace" and Story.visited_night == 4
	is_right = is_right and Commission.due().client_id == &"grace" and run.plain_count() == 3
	match fate:
		DreamRecord.Fate.CLEARED:
			is_right = is_right and _owned().has(&"umbrella")
		DreamRecord.Fate.KEPT:
			is_right = is_right and Links.has_skill(&"whisper") and _owned().has(&"umbrella")
		DreamRecord.Fate.RETURNED:
			is_right = is_right and _owned().has(&"umbrella_gift") and not _owned().has(&"umbrella")
	run._check("%s：Ines 走了他才來，簽票、入夢、決定去留，到第四晚" % title, is_right)


## 第四晚：Grace。三種去留都到第五晚，接著是前面的人回來。
func _check_later(who: StringName, fate: DreamRecord.Fate) -> void:
	var words: Array = LATER[who]
	var night: int = Commission.MAINS.keys().find(who) + 1
	var title := "%s %s" % [Commission.PLANS[who][0], DawnView.FATES[fate]]
	_begin()
	Story.night = night
	Story.visited_night = night
	for index: int in night - 1:
		_keep(&"", Commission.MAINS.keys()[index], index + 1).fate = DreamRecord.Fate.CLEARED
	await run._open_shop()
	var shop := run._shop
	await run._until(func() -> bool: return not shop.is_busy)
	var is_right := shop.guest_id == who and Story.offered == null
	shop.ticket.instant_answer = 0
	await shop.interact(&"guest")
	is_right = is_right and Story.job != null and Story.job.client_id == who
	is_right = is_right and Story.job.tier == night and Story.job.place == Commission.MAINS[who][2]
	await run._open_dream()
	var room := run._room
	is_right = is_right and words[0] in room.story.subtitle and room.theme.title == words[1]
	room.build_arena(1)
	is_right = is_right and room.boss.data.title == words[2]
	Story.finish_dream(0)
	await run._open_shop()
	shop = run._shop
	await run._until(func() -> bool: return shop.choice.visible)
	is_right = is_right and shop.guest_id == who and shop.guest.action == "sleep"
	await run._seconds(0.9)
	await run._shot("29_%s_%d" % [who, fate])
	shop.choice.close(fate)
	await run._until(func() -> bool: return Story.night == night + 1 and not shop.is_busy)
	is_right = is_right and Story.fate_of(who) == fate
	is_right = is_right and shop.guest_id == shop._visitor() and shop.guest_id != &""
	is_right = is_right and Commission.due() != null
	is_right = is_right and run.plain_count() == 3
	match fate:
		DreamRecord.Fate.CLEARED:
			is_right = is_right and _owned().has(Gear.find_legend(Commission.legend_of(who), false).id)
		DreamRecord.Fate.KEPT:
			is_right = is_right and Links.has_skill(Commission.skill_of(who))
			is_right = is_right and _owned().has(Gear.find_legend(Commission.legend_of(who), false).id)
		DreamRecord.Fate.RETURNED:
			var gift := Gear.find_legend(Commission.legend_of(who), true)
			is_right = is_right and _owned().has(gift.id)
	run._check("%s：第 %d 晚簽票、入夢、決定去留" % [title, night], is_right)


## 故事裡的末班車：第一次進門回到起點，拿到票才到王那裡，打倒牠會留下最後那段走位。
func _check_last_bus() -> void:
	_begin()
	Story.night = 5
	Story.accept(Commission.main(&"walt"))
	await run._open_dream()
	var room := run._room
	var hero := room.player
	room.set_physics_process(false)
	hero.set_physics_process(false)
	for enemy: TdEnemy in room.enemies():
		enemy.set_physics_process(false)
	room.exit_marker.is_open = true
	hero.place(room.exit_marker.ground)
	await room._leave()
	var is_right := room.loop.lap == 2 and "開完" in room.story.subtitle and not room.is_arena
	hero.place(room.loop.bench + Vector2(34, 0))
	room.loop.advance(0.02)
	is_right = is_right and "沒剪過" in room.story.subtitle
	hero.place(room.exit_marker.ground)
	room._leave()
	await run._until(func() -> bool: return room.is_arena)
	hero.set_physics_process(false)
	room.boss.set_physics_process(false)
	for index: int in 90:
		hero.tick(0.02)
	run._fell(room.boss)
	var tape: Array = Story.tapes.get("walt", [])
	is_right = is_right and tape.size() > 15 and (tape[0] as String).split(",").size() == 6
	run._clear_saves(PATH)
	Story.save_path = PATH
	Story.finish_dream(0)
	Story.save()
	Story.tapes = {}
	is_right = is_right and Story.load_game()
	is_right = is_right and (Story.tapes.get("walt", []) as Array).size() == tape.size()
	run._clear_saves(PATH)
	Story.save_path = ""
	run._check("末班車要繞兩圈才到王那裡，打倒牠會記下最後那段", is_right, "%d 格" % tape.size())


## 從架上歸還主線的夢，東西和話留在門口；人就在櫃台前的話，當面說完就走。
func _check_sent_back() -> void:
	_begin()
	Story.night = 2
	Story.visited_night = 1
	_keep(&"", &"paul", 1)
	_keep(&"", &"ines", 1)
	await run._open_shop()
	var shop := run._shop
	await run._until(func() -> bool: return shop.guest != null and not shop.is_busy)
	var is_right := shop.guest_id == &"ines"
	var view := shop.rack
	for dream: DreamRecord in Story.kept():
		# 每處置完一個，選項會自己跳回第一個。
		view.act = LinkView.RETURN
		view._is_sure = true
		view._do_act(dream)
	is_right = is_right and view.sent_back.size() == 2 and _owned().has(&"milk_tooth_gift")
	await shop._hear_from(view.sent_back)
	is_right = is_right and shop.guest == null and Story.visited_night == 2
	var note := StoryLines.sent_back(&"paul")
	is_right = is_right and "手電筒" in note[0].text and note[1].text.begins_with("「這支給你")
	is_right = is_right and "不太記得" in StoryLines.sent_back(&"paul", true)[1].text
	run._check("從架上還夢，話會留在門口；人在櫃台前就當面說完", is_right, "%s %d %s" % [
		_owned(), view.sent_back.size(), shop.guest
	])


## 電話一晚自己響七聲。對話裡叫它響的不算，換晚和讀檔後照記著的繼續。
func _check_rings() -> void:
	_begin()
	await run._open_shop()
	var phone := run._shop.phone
	phone.set_process(false)
	# Paul 還沒簽票，留兩聲給對話。
	for index: int in 1200:
		phone.advance(0.05)
	var is_kept := Story.rings == StoryLines.RINGS - 2
	Story.accept(Commission.main(&"paul"))
	for index: int in 1200:
		phone.advance(0.05)
	var is_right := is_kept and Story.rings == StoryLines.RINGS and not phone.is_ringing()
	Story.job = null
	Story.rings = StoryLines.RINGS - 1
	phone.ring_now()
	phone.advance(0.05)
	is_right = is_right and phone.is_ringing() and Story.rings == StoryLines.RINGS
	# 沒有主線的晚上，不用替對話留。
	Story.night = Commission.PLANS.size() + 1
	Story.rings = 0
	for index: int in 1200:
		phone.advance(0.05)
	is_right = is_right and Story.rings == StoryLines.RINGS
	run._check("電話一晚響七聲就停，換晚重新算", is_right, str(Story.rings))


## 忘掉的那招放不出來，也不進冷卻；輪流忘，王的場地一樣算。
func _check_forget(room: TdRoom) -> void:
	var player := room.player
	var is_right := player.forgotten == null and room._forget_left > 10.0
	room._forget_left = room.theme.forget_every
	room._tick_forget(14.9)
	is_right = is_right and player.forgotten == null
	room._tick_forget(0.2)
	var first := player.forgotten
	is_right = is_right and first == player.skills[0]
	player._wanted_skill = first
	player._skill_buffer = 0.2
	player.skill_gap_left = 0.0
	first.cooldown_left = 0.0
	is_right = is_right and not player._try_skill() and first.cooldown_left == 0.0
	room._tick_forget(5.1)
	is_right = is_right and player.forgotten == null
	room._tick_forget(9.8)
	is_right = is_right and player.forgotten == null
	room._tick_forget(0.3)
	is_right = is_right and player.forgotten == player.skills[1]
	room.build_arena(1)
	is_right = is_right and player.forgotten == null
	room._tick_forget(15.1)
	is_right = is_right and player.forgotten != null
	run._check("Theo 的夢每 15 秒忘掉一招，5 秒後想起來，輪流忘", is_right)
	var pair := room.enemies().filter(func(foe: TdEnemy) -> bool: return not foe.is_guard)
	is_right = pair.is_empty()
	run._check("王的場地裡只有認不得的人", is_right and room.boss.data.title == "認不得的人")


## 窗外的人一晚比一晚近，天亮就看不到，也不會畫到窗框外面。
func _check_window() -> void:
	_begin()
	await run._open_shop()
	var street: ShopWindow = run._shop.get_children().filter(
		func(node: Node) -> bool: return node is ShopWindow
	)[0]
	var is_right := street.is_visible_in_tree()
	var before := 0
	for night: int in range(1, 11):
		var size := 0
		var image := ShopWindow._paint(ShopWindow.stand(night), true)
		for y: int in image.get_height():
			for x: int in image.get_width():
				if image.get_pixel(x, y).a > 0.9:
					size += 1
					var at := Vector2(ShopWindow.AREA.position) + Vector2(x + 0.5, y + 0.5)
					is_right = is_right and ShopWindow.is_glass(at)
		is_right = is_right and size > before * 1.05
		before = size
	is_right = is_right and ShopWindow.stand(10).z > ShopWindow.stand(1).z * 4.0
	run._shop.phone.set_process(false)
	run._shop.phone._is_ringing = true
	street._process(0.0)
	is_right = is_right and street._was_lit
	run._shop.phone._is_ringing = false
	street._process(0.0)
	is_right = is_right and not street._was_lit
	run._shop.set_light("dawn")
	street._process(0.0)
	is_right = is_right and not street.visible
	run._check("窗外的人一晚比一晚近，天亮就不在", is_right, "第十晚 %d 點" % before)


static func _is_paper(sprite: DreamSprite, atlas: DreamAtlas) -> bool:
	var area: Array = atlas.parts["decal_trace"][0]
	return sprite.region_rect.position == Vector2(area[0], area[1])


## 主線的夢最深處有那個人的東西，遠處有一點光，走近就不見；散客借同一張地圖時都沒有。
func _check_traces() -> void:
	var is_right := true
	var seen: Array[String] = []
	for who: StringName in [
		&"ines", &"paul", &"theo", &"grace", &"walt", &"mara", &"oscar", &"lena", &"former", &"",
	]:
		_begin()
		var job := Commission.main(who) if who != &"" else Commission.random_one(
			RandomNumberGenerator.new(), 3
		)
		if who == &"":
			job.place = &"doors"
		Story.accept(job)
		await run._open_dream()
		var room := run._room
		var kids := room.world.get_children()
		var prints := kids.filter(func(node: Node) -> bool: return node is DreamPrints)
		var lights := kids.filter(func(node: Node) -> bool: return node is TdFarLight)
		var wanted := 0 if who == &"" else 1
		is_right = is_right and prints.size() == wanted and lights.size() == wanted
		var papers := kids.filter(func(node: Node) -> bool:
			return node is DreamSprite and _is_paper(node as DreamSprite, room.theme.atlas))
		is_right = is_right and papers.size() == wanted * DreamScenery.MAX_TRACES
		seen.append("%d%d%d" % [prints.size(), lights.size(), papers.size()])
		if who == &"" or lights.is_empty():
			continue
		var far: TdFarLight = lights[0]
		var way := room.exit_marker.position - room.player.position
		for index: int in 300:
			far.advance(0.02)
		is_right = is_right and far.shown == 1.0
		is_right = is_right and way.dot(far.position - room.player.position) > 0.0
		# 朝著光直跑，跑到之前就要不見。
		var hero := room.player
		var left := 1.0
		for index: int in 200:
			var gap := far.position - hero.position
			if gap.length() < 12.0 or far.shown == 0.0:
				left = far.shown
				break
			hero.position += gap.normalized() * hero.tuning.speed_px() * 0.02
			far.advance(0.02)
		is_right = is_right and left == 0.0
		room.build_arena(1)
		for node: Node in room.world.get_children():
			if node is TdFarLight and not node.is_queued_for_deletion():
				(node as TdFarLight).advance(0.02)
				is_right = is_right and not (node as TdFarLight).visible
	run._check("主線的夢有遠處的光和他的東西，散客借地圖時沒有", is_right, " ".join(seen))
