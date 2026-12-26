class_name LateKingCheck
extends KingCheck
## 第六到十晚的五隻王。每招都會出手、打得到人、也躲得掉；引擎自己跑也不會卡住。

## 哪張地圖、哪位客人的王、牠的四招。
var kings: Array[Array] = [
	["flower", "Mara", {
		TdBoss.Move.CLAP: "合掌", TdBoss.Move.SNIP: "剪刀",
		TdBoss.Move.RIBBON: "緞帶", TdBoss.Move.PETALS: "花瓣",
	}],
	["lotto", "Oscar", {
		TdBoss.Move.DRAW: "開獎", TdBoss.Move.TOPPLE: "倒下",
		TdBoss.Move.SWEEP: "橫掃", TdBoss.Move.SAME: "同一組號碼",
	}],
	["poles", "Lena", {
		TdBoss.Move.HEAVE: "隆起", TdBoss.Move.CRACK: "裂開",
		TdBoss.Move.SWEEP: "橫掃", TdBoss.Move.RISE: "整條路起來",
	}],
	["road", "前任掌櫃", {
		TdBoss.Move.FAR: "遠處的燈", TdBoss.Move.BEAM: "遠光燈",
		TdBoss.Move.BRAKE: "煞車", TdBoss.Move.BOTH: "兩對燈",
	}],
	["home", "哥哥", {
		TdBoss.Move.RINGS: "鈴聲", TdBoss.Move.CORD: "電話線",
		TdBoss.Move.STOMP: "踩踏", TdBoss.Move.EIGHTH: "第八聲",
	}],
]


func all() -> void:
	for plan: Array in kings:
		room.dream_index = RunnerScript.DREAMS.find(plan[0] as String)
		var moves: Dictionary[TdBoss.Move, String] = {}
		moves.assign(plan[2] as Dictionary)
		var who := plan[1] as String
		var beside: Array[TdBoss.Move] = []
		for option: TdBoss.Move in [TdBoss.Move.RIBBON, TdBoss.Move.EIGHTH]:
			if moves.has(option):
				beside.append(option)
		_check_moves(who, moves, beside)
		for option: TdBoss.Move in beside:
			_check_beside(who, option, moves[option])
		await _check_alone(who, moves)
		_check_dodge(who, moves)
		# ponytail: 這裡是一階、開場裝備。照每晚階級量的秒數在 tools/balance.py。
		run._test_boss_fight("機器人打得倒 %s 的王" % who, 150.0)
	room.dream_index = 0
	run._reset()


## 貼近牠才安全的招：站遠了會中，站在牠面前不會。
func _check_beside(who: String, option: TdBoss.Move, title: String) -> void:
	var lost: Array[float] = []
	for gap: float in [130.0, 50.0]:
		_enter()
		hero.place(king.ground + Vector2.RIGHT * gap)
		king._begin(option)
		var before := hero.health
		_tick(3.0)
		lost.append(before - hero.health)
		hero.heal(100.0)
	run._check(
		"%s 的王「%s」：站遠了會中，靠近就安全" % [who, title],
		lost[0] > 0.0 and lost[1] == 0.0, str(lost)
	)


## 讓引擎自己跑：每一招都會收尾，不會停在半路。
func _check_alone(who: String, moves: Dictionary[TdBoss.Move, String]) -> void:
	var is_right := true
	var longest := 0.0
	Engine.physics_ticks_per_second = 480
	Engine.time_scale = 8.0
	Engine.max_physics_steps_per_frame = 32
	for option: TdBoss.Move in moves:
		_enter()
		king.is_enraged = true
		king.set_physics_process(true)
		king._begin(option)
		var spent := 0.0
		while spent < 14.0 and is_instance_valid(king) and king.move == option:
			await run.get_tree().physics_frame
			spent += STEP
			hero.heal(100.0)
		longest = maxf(longest, spent)
		is_right = is_right and is_instance_valid(king) and king.move != option
		king.set_physics_process(false)
	Engine.physics_ticks_per_second = 60
	Engine.time_scale = 1.0
	Engine.max_physics_steps_per_frame = 8
	run._check("%s 的王：讓引擎自己跑，每招都會收尾" % who, is_right, "最長 %.1f 秒" % longest)
