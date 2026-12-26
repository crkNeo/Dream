class_name AimHelp
## 幫玩家對準。揮打會轉向游標那一側的敵人；丟的和砸的，指著誰的身體才修正。
## 只看畫面上看得到的東西：方向、距離、游標指著誰。躲起來的王和真假分身都不會因此露餡。

## 揮打差一點打不到時，最多多跨多遠。
const STEP_IN := 16.0
## 游標離敵人的身體多遠還算指著他，單位是畫面像素。
const POINT_EDGE := 6.0
## 推著右搖桿時，只看這個方向附近的敵人。1 是正前方。
const STICK_FACING := 0.8
## 推著右搖桿時，方向已經轉到選中的敵人，揮打只認他，不能再偏一次。
const SAME_WAY := 0.99


## 揮打要打誰。游標指著的優先，再來是游標那一側最近的；打不到就回傳空的。
static func swing(player: TdPlayer, step: AttackStep) -> TdActor:
	var far := step.reach + step.lunge + STEP_IN
	var pointed := under_cursor(player, far)
	if pointed != null:
		return pointed
	var least := SAME_WAY if player.is_stick_aiming else 0.0
	var best: TdActor = null
	var best_rank := INF
	for enemy: TdActor in _seen(player, far):
		var facing := _facing(player, enemy)
		var rank := enemy.ground.distance_to(player.ground) * (1.4 - 0.4 * facing)
		if facing > least and rank < best_rank:
			best_rank = rank
			best = enemy
	return best


## 還差多遠才打得到，要多跨幾步。
## 玩家正在往後退就不跨；跨過去會站進敵人的攻擊範圍也不跨。
static func step_in(player: TdPlayer, target: TdActor, step: AttackStep) -> float:
	var way := target.ground - player.ground
	if player.move_direction.dot(way) < 0.0:
		return 0.0
	var more := clampf(_gap(player, target) - step.reach - step.lunge + 4.0, 0.0, STEP_IN)
	var spot := player.ground + way.normalized() * (step.lunge + more)
	return more if more > 0.0 and _is_safe(player, spot) else 0.0


## 丟東西的方向。沒有指著誰的身體，就完全照原本的方向，抓提前量才不會被改掉。
static func line(player: TdPlayer, reach: float) -> Vector2:
	var target := under_cursor(player, reach)
	return player.look if target == null else (target.ground - player.ground).normalized()


## 砸東西的位置。游標指著誰的身體，就砸在他腳下。
static func spot(player: TdPlayer, reach: float) -> Vector2:
	var target := under_cursor(player, reach)
	return player.target_point if target == null else target.ground


## 游標在畫面上指著誰的身體。敵人是站著的，指著頭的時候，游標底下的地面其實在他背後。
## 前後疊在一起時，算畫在前面的那個。推著右搖桿時沒有游標，照推的方向就好。
static func under_cursor(player: TdPlayer, reach: float) -> TdActor:
	if player.is_stick_aiming:
		return null
	var cursor := TdMap.to_screen(player.target_point)
	var front: TdActor = null
	var behind: TdActor = null
	var is_facing_any := false
	for enemy: TdActor in _seen(player, reach):
		var is_ahead := _facing(player, enemy) > 0.0
		is_facing_any = is_facing_any or is_ahead
		if not _is_on(cursor, enemy as TdEnemy):
			continue
		if is_ahead and (front == null or enemy.position.y > front.position.y):
			front = enemy
		elif not is_ahead and (behind == null or enemy.position.y > behind.position.y):
			behind = enemy
	# 高大的王站在主角前面時，身體會蓋到主角另一側。那一側有別的敵人，就是要打那邊。
	return behind if front == null and not is_facing_any else front


static func _is_on(cursor: Vector2, enemy: TdEnemy) -> bool:
	var offset := cursor - enemy.position
	var is_level := offset.y < POINT_EDGE * 2.0 and offset.y > -enemy.tall - POINT_EDGE
	return is_level and absf(offset.x) <= enemy.radius + POINT_EDGE


## 看得到、搆得到、而且不是正在幫忙的。
static func _seen(player: TdPlayer, reach: float) -> Array[TdActor]:
	return player.living_enemies().filter(func(actor: TdActor) -> bool:
		var enemy := actor as TdEnemy
		if enemy == null or not enemy.visible or enemy.is_charmed():
			return false
		if enemy.ground == player.ground or _gap(player, enemy) > reach:
			return false
		return player.map == null or player.map.has_sight(player.ground, enemy.ground))


static func _facing(player: TdPlayer, enemy: TdActor) -> float:
	return (enemy.ground - player.ground).normalized().dot(player.look)


## 離他的身體邊緣多遠。
static func _gap(player: TdPlayer, enemy: TdActor) -> float:
	return enemy.ground.distance_to(player.ground) - enemy.radius


## 站在這裡會不會被正在預告的攻擊打到。
static func _is_safe(player: TdPlayer, at: Vector2) -> bool:
	for actor: TdActor in player.living_enemies():
		var enemy := actor as TdEnemy
		if enemy == null or not enemy.is_warning():
			continue
		if enemy.ground.distance_to(at) <= enemy.strike_reach + player.radius:
			return false
	for node: Node in player.get_parent().get_children():
		var hazard := node as TdHazard
		if hazard != null and hazard.covers(at, player.radius):
			return false
	return true
