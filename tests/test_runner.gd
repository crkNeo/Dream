extends Node
## 自動檢查。在編輯器打開這個場景按 F6，結果寫到 tests/output/result.txt。
## 命令列：godot --headless --path . res://tests/test_runner.tscn

const ROOM := preload("res://scenes/test_room.tscn")
const STEP := 1.0 / 60.0
const EXPECTED_CHECKS := 32
const OUTPUT := "res://tests/output"

var _lines: Array[String] = []
var _checked := 0
var _failed := 0
var _room: TestRoom
var _player: Player


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	seed(7)
	_test_damage()
	_test_hitstop()
	await _test_move()
	await _test_dodge()
	await _test_combo()
	await _test_dodge_cancel()
	await _test_enemy()
	await _test_down_and_reset()
	if _checked != EXPECTED_CHECKS:
		_failed += 1
		_lines.append("[沒過] 應檢查 %d 項，只做了 %d 項" % [EXPECTED_CHECKS, _checked])
	if DisplayServer.get_name() != "headless":
		await _take_shots()
	_lines.append("結果：%s（失敗 %d 項）" % ["全部通過" if _failed == 0 else "有項目沒過", _failed])
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
	var file := FileAccess.open(OUTPUT + "/result.txt", FileAccess.WRITE)
	if file != null:
		file.store_string("\n".join(_lines) + "\n")
		file.close()
	for line: String in _lines:
		print(line)
	get_tree().quit(mini(_failed, 1))


func _check(title: String, passed: bool, detail: String = "") -> void:
	_checked += 1
	if not passed:
		_failed += 1
	var mark := "[過]" if passed else "[沒過]"
	var extra := "" if detail == "" else "：" + detail
	_lines.append("%s %s%s" % [mark, title, extra])


## 開一間新房間並停掉自動更新，由測試一格一格推進。
func _open_room() -> void:
	if _room != null:
		_room.queue_free()
		await get_tree().process_frame
	_room = ROOM.instantiate() as TestRoom
	add_child(_room)
	await get_tree().process_frame
	_player = _room.player
	_player.scripted = true
	_player.set_physics_process(false)
	_room.set_physics_process(false)
	for enemy: Enemy in _room.enemies():
		enemy.set_physics_process(false)
	_room.reset_room()


func _step(seconds: float) -> void:
	for index: int in roundi(seconds / STEP):
		_player.tick(STEP)


func _test_damage() -> void:
	var manual := Damage.base_amount(20.0, 1.6, 0.5, [0.3])
	var auto := Damage.base_amount(20.0, 1.6, 0.5, [0.3], Damage.AUTO_POWER)
	_check("傷害公式符合 GDD 的 62.4", is_equal_approx(manual, 62.4), "%.2f" % manual)
	_check("自動觸發符合 GDD 的 43.7", absf(auto - 43.68) < 0.01, "%.2f" % auto)
	_check("爆擊率 7% 加 300% 等於 28%", is_equal_approx(Damage.crit_chance(0.07, 3.0), 0.28))
	_check("爆擊率上限 75%", is_equal_approx(Damage.crit_chance(0.5, 3.0), 0.75))


func _test_hitstop() -> void:
	Feel.reset()
	_check("沒命中時不停頓", not Feel.is_frozen())
	Feel.freeze(0.04)
	var ticks := 0
	Feel.advance(STEP)
	while Feel.is_frozen() and ticks < 60:
		ticks += 1
		Feel.advance(STEP)
	var seconds := ticks * STEP
	_check("停頓在 0.04 到 0.08 秒", seconds >= 0.04 and seconds <= 0.08, "%.3f 秒" % seconds)
	Feel.reset()


func _test_move() -> void:
	await _open_room()
	_player.move_axis = 1.0
	_step(0.5)
	var start := _player.position.x
	_step(1.0)
	var tiles := (_player.position.x - start) / _player.tuning.tile
	_check("每秒移動 5 格", absf(tiles - 5.0) < 0.05, "%.2f 格" % tiles)
	_player.move_axis = -1.0
	_step(10.0)
	_check("走不出房間", _player.position.x >= TestRoom.EDGE, "x=%.0f" % _player.position.x)


func _test_dodge() -> void:
	await _open_room()
	var start := _player.position.x
	_player.press_dodge()
	_step(STEP)
	_check("按下後下一格就開始閃避", _player.state == Player.State.DODGE)
	_check("閃避時無敵", _player.is_invulnerable())
	_step(0.5)
	var tiles := (_player.position.x - start) / _player.tuning.tile
	_check("閃避距離 3 格", absf(tiles - 3.0) < 0.1, "%.2f 格" % tiles)
	_check("閃避後不再無敵", not _player.is_invulnerable())
	_player.press_dodge()
	_step(STEP)
	_check("冷卻中不能再閃", _player.state != Player.State.DODGE)
	_step(STEP * 34.0)
	_player.press_dodge()
	_step(STEP * 5.0)
	_check("1.17 秒還不能閃", _player.state != Player.State.DODGE)
	_step(STEP * 4.0)
	_check("1.2 秒後可以再閃", _player.state == Player.State.DODGE)


func _test_combo() -> void:
	await _open_room()
	var dummy := _room.enemies()[0]
	_player.position.x = dummy.position.x - 40.0
	var steps: Array[int] = []
	var hits: Array[float] = []
	_player.attack_started.connect(func(index: int) -> void: steps.append(index))
	_player.attack_landed.connect(func(_target: Actor, hit: HitInfo) -> void: hits.append(hit.amount))
	_player.press_attack()
	_step(STEP)
	_check("按下後下一格就出招", _player.state == Player.State.ATTACK)
	_player.attack_held = true
	_step(1.0)
	_player.attack_held = false
	_step(1.0)
	_check("三段依序接上", steps.slice(0, 3) == [0, 1, 2], str(steps))
	_check("每段只打中一次", hits.size() == steps.size(), "%d 段、%d 次命中" % [steps.size(), hits.size()])
	var fair := true
	for amount: float in hits:
		if not (is_equal_approx(amount, 20.0) or is_equal_approx(amount, 30.0)):
			fair = false
	_check("傷害是 20，爆擊是 30", fair, str(hits))
	var slowest := 0.0
	for step: AttackStep in _player.tuning.combo:
		slowest = maxf(slowest, step.startup)
	_check("出招不超過 0.1 秒", slowest <= 0.1001, "%.2f 秒" % slowest)
	_step(1.0)
	steps.clear()
	_player.press_attack()
	_step(STEP)
	_check("停太久會從第一段開始", steps == [0], str(steps))


func _test_dodge_cancel() -> void:
	await _open_room()
	var step := _player.tuning.combo[0]
	_player.press_attack()
	_step(STEP)
	_player.press_dodge()
	_step(STEP * 2.0)
	_check("出招中不能取消", _player.state == Player.State.ATTACK)
	_step(step.hit_end())
	_check("收招可用閃避取消", _player.state == Player.State.DODGE)


func _test_enemy() -> void:
	await _open_room()
	var enemy := _room.enemies()[1]
	enemy.position.x = _player.position.x + 40.0
	enemy.tick(STEP)
	_check("敵人先預告", enemy.state == Enemy.State.WINDUP)
	var waited := 0.0
	while _player.health >= _player.max_health and waited < 3.0:
		enemy.tick(STEP)
		waited += STEP
	_check("預告至少 0.4 秒才打中", waited >= 0.4 and waited < 3.0, "%.2f 秒" % waited)
	_check("受傷扣 12 睡意", is_equal_approx(_player.health, 88.0), "剩 %.0f" % _player.health)

	_room.reset_room()
	var dodges: Array[int] = []
	_player.dodged_attack.connect(func() -> void: dodges.append(1))
	enemy.position.x = _player.position.x + 40.0
	enemy.tick(STEP)
	while enemy.state == Enemy.State.WINDUP and enemy.state_time < enemy.windup_time - STEP * 2.5:
		enemy.tick(STEP)
	_player.move_axis = 1.0
	_player.press_dodge()
	for index: int in 20:
		_player.tick(STEP)
		enemy.tick(STEP)
	_check("抓準時機閃避不受傷", is_equal_approx(_player.health, 100.0), "剩 %.0f" % _player.health)
	_check("閃過會通知一次", dodges.size() == 1, "%d 次" % dodges.size())

	_room.reset_room()
	enemy.position.x = _player.position.x + 40.0
	enemy.tick(STEP)
	_player.move_axis = 0.0
	_player._start_attack(2)
	_step(0.2)
	_check("第三段會打斷敵人", enemy.state == Enemy.State.STAGGER)


func _test_down_and_reset() -> void:
	await _open_room()
	var hit := HitInfo.new()
	hit.amount = 999.0
	_player.take_hit(hit)
	_check("睡意歸零會驚醒", _player.state == Player.State.DOWN)
	_check("驚醒後不再受傷", not _player.take_hit(hit))
	_room.reset_room()
	_check("重來後恢復", _player.is_alive() and _player.state == Player.State.FREE)


## 有畫面時才拍，讓人檢查佔位圖與介面。
func _take_shots() -> void:
	await _open_room()
	var dummy := _room.enemies()[0]
	var chaser := _room.enemies()[1]
	_player.position.x = dummy.position.x - 42.0
	await _shot("1_idle")
	for index: int in 3:
		_player.press_attack()
		_step(STEP)
		_step(_player.current_step().hit_end())
		await _shot("%d_swing_%d" % [index + 2, index + 1])
		_step(_player.current_step().chain_time() - _player.state_time)
	_step(1.0)
	_player.move_axis = -1.0
	_player.press_dodge()
	_step(0.12)
	await _shot("5_dodge")
	_step(1.0)
	_player.move_axis = 0.0
	chaser.position.x = _player.position.x + 44.0
	for index: int in 25:
		chaser.tick(STEP)
	await _shot("6_warning")


func _shot(title: String) -> void:
	for index: int in 12:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	image.save_png(ProjectSettings.globalize_path("%s/%s.png" % [OUTPUT, title]))
