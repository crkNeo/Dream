class_name TdRecall
extends TdHazard
## 委託詞綴「記得特別清楚」：敵人倒下的地方，再出現一次牠的攻擊。

const WAIT := 1.0

var map: TdMap


static func create(enemy: TdEnemy, player: TdPlayer) -> TdRecall:
	var recall := TdRecall.new()
	recall.map = enemy.map
	recall.ground = enemy.ground
	recall.aim = (player.ground - enemy.ground).normalized()
	if recall.aim == Vector2.ZERO:
		recall.aim = enemy.aim
	recall.windup = WAIT
	recall.damage = enemy.damage
	recall.reach = enemy.strike_reach
	recall.half_angle = enemy.strike_half_angle
	recall.shape = Shape.SECTOR
	if enemy is TdThrower:
		# 丟東西的隔著距離打，所以落在主角腳下。
		recall.shape = Shape.CIRCLE
		recall.ground = player.ground
		recall.reach = TdThrower.BLAST
	elif enemy.charge_speed > 0.0:
		recall.shape = Shape.LANE
		recall.half_width = enemy.radius + 3.0
		while recall.reach > 16.0 and not recall.map.has_sight(
			recall.ground, recall.ground + recall.aim * recall.reach
		):
			recall.reach -= 8.0
	recall.position = TdMap.to_screen(recall.ground).round()
	return recall


## 隔著牆打不到。
func strike(player: TdPlayer) -> void:
	if map.has_sight(ground, player.ground):
		super(player)
