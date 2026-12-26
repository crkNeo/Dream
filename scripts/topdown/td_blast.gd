class_name TdBlast
extends Node2D
## 輔助「倒下爆開」：敵人倒下的地方，隔一下就炸開。隔一下才看得出是一個接一個。

const DELAY := 0.12

## 烙印「叫錯名字」正在炸，這時倒下的不會再叫一次。
static var is_calling := false

var player: TdPlayer
var fuse: SupportData
## 炸倒的會不會接著炸。
var is_chain := true
## 是烙印「叫錯名字」炸的。
var is_name := false
var ground := Vector2.ZERO
var amount := 0.0
var age := 0.0


## 沒有接輔助、是裝備炸開的，才會另外給 lone。
static func create(from: TdPlayer, fallen: TdEnemy, lone: SupportData = null) -> TdBlast:
	var blast := TdBlast.new()
	blast.player = from
	blast.fuse = lone if lone != null else fallen.fuse
	blast.is_chain = lone == null
	blast.ground = fallen.ground
	var level := from.talents.total(&"support") if blast.is_chain else 0.0
	blast.amount = fallen.max_health * blast.fuse.burst * (1.0 + Damage.SUPPORT_STEP * level)
	return blast


func _physics_process(delta: float) -> void:
	if not Feel.is_frozen():
		advance(delta)


func advance(delta: float) -> void:
	age += delta
	if age < DELAY or is_queued_for_deletion():
		return
	queue_free()
	var reach := fuse.burst_radius * TdMap.TILE
	player.blasted.emit(ground, reach)
	is_calling = is_name
	for foe: TdActor in player.living_enemies():
		if foe.ground.distance_to(ground) > reach + foe.radius * 0.5:
			continue
		if player.map != null and not player.map.has_sight(ground, foe.ground):
			continue
		var hit := HitInfo.new()
		hit.amount = amount
		hit.look = &"blast"
		hit.knockback = 60.0
		# 被炸到的倒下也會炸，一路傳下去。
		hit.burst = fuse if is_chain else null
		player.deal(foe, hit, (foe.ground - ground).normalized(), 0.0, 3.0)
	is_calling = false
