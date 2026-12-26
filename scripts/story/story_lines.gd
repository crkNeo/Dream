class_name StoryLines
extends RefCounted
## 所有對話。每段的字數不超過 80 字，由自動檢查把關。

const KEEPER := &"keeper"
const INES := &"ines"
const PAUL := &"paul"
const THEO := &"theo"
const GRACE := &"grace"
const WALT := &"walt"
## 電話每晚響幾聲。那一晚 Ines 打了七次；之後每晚，哥哥也讓它響七聲才掛。
const RINGS := 7
## 旁白沒有立繪。
const NONE := &""
## 稱呼用「她」的客人，其他用「他」。
const WOMEN: Array[StringName] = [INES, GRACE, &"mara", &"lena"]
## 王停下來時，畫面上的兩條路。只說會發生什麼，不說好壞。
const WAYS: Array[String] = ["打倒牠，%s會忘記。", "放下燈，%s會記得。"]
## 選完之後，主角走到客人面前說的話。第六晚以前聽不到自己的聲音。
const UNHEARD := "（你對%s說了一句話。你聽不見自己說了什麼。）"
## 客人聽完回的那一句。
const REPLIES: Dictionary[StringName, String] = {
	INES: "……真的可以嗎？",
	PAUL: "……你看得到路？",
	THEO: "可是，傘是你的。",
	GRACE: "可是，你的外套還在我這。……那天很冷吧？",
	WALT: "……不用道歉。是我沒有停車。",
}
## 回完那一句之後，兩條路才分開：舉起燈，他當面忘記；放下燈，他當面記得。
const LEFTOVERS: Dictionary[StringName, Array] = {
	INES: ["……奇怪。我剛剛在跑什麼？", "七通。……我每一通都記得。"],
	PAUL: ["……您好，我們見過嗎？要不要買手電筒？這支很亮。", "對不起。它真的不太亮。"],
	THEO: ["……裡面那位老先生，是你家人嗎？", "他又要問我找誰了。……我回去陪他。"],
	GRACE: ["……抱歉，你是哪個部門的？", "第一個名字，我念得出來了。"],
	WALT: ["……這位客人，要搭車嗎？今天還有位子。", "車停下來了。……她在看我。"],
}
## 開頭動畫的字幕。病人沒說要打給誰，也沒說自己是誰。
const PROLOGUE: Dictionary[StringName, String] = {
	&"who": "Ines，夜班護理師",
	&"hung": "大衣幫你掛在椅背上了。",
	&"thanks": "謝謝。",
	&"ask": "可以幫我打給家人嗎？",
	&"yes": "好。",
	&"sit": "我坐這裡幫你打。",
	&"nobody": "還是沒有人接。",
	&"fine": "沒關係。",
	&"enough": "不要再打了。",
	&"bell": "有事就按鈴，",
	&"vow": "我馬上到。",
	&"ran": "我跑到的時候，",
	&"late": "他已經沒有呼吸了。",
	&"since": "從那天起，",
	&"dream": "我每晚都夢到這條走廊。",
	&"again": "那個人又來了。",
	&"blot": "妳先喘口氣。",
	&"stop": "不要過來。",
	&"deaf": "我不想聽。",
	&"you": "你，就是那件大衣。",
}
## 開頭漫畫裡畫出來的聲音，關掉聲音也看得到。
const COMIC_SOUNDS: Dictionary[StringName, String] = {
	&"ring": "嘟", &"bell": "鈴！", &"step": "噠",
}


class Line:
	extends RefCounted
	var who := &""
	var text := ""
	## ring：這時候電話響。
	var cue := &""


static func line(who: StringName, text: String, cue: StringName = &"") -> Line:
	var made := Line.new()
	made.who = who
	made.text = text
	made.cue = cue
	return made


## 第一晚醒來。先是燈，看過自己的當票，再是當票下面壓著的紙條。
static func opening() -> Array[Array]:
	var woken: Array[Line] = [line(KEEPER, "……燈還是熱的。誰剛用過？")]
	var note: Array[Line] = [
		line(KEEPER, "簽名是我的字。抵押品那一欄，是空的。"),
		line(NONE, "「這裡收夢。睡不好的人，會自己走進來。讓他押一樣東西，坐那張椅子。你提燈進去。」"),
		line(NONE, "「這些我都教過你。你大概又忘了。」"),
	]
	return [woken, note]


## 主線的客人第一次來。長的拆成幾段，中間客人會動一下。
static func first(who: StringName) -> Array[Array]:
	if LateLines.has(who):
		return LateLines.first(who)
	match who:
		PAUL:
			return _paul_first()
		THEO:
			return _theo_first()
		GRACE:
			return _grace_first()
		WALT:
			return _walt_first()
	return _ines_first()


## 說過了，還沒簽。
static func waits(who: StringName) -> Array[Line]:
	if LateLines.has(who):
		return LateLines.waits(who)
	match who:
		PAUL:
			return [line(PAUL, "不急。等人開門，我很會。")]
		THEO:
			return [line(THEO, "我不能待太久。他醒了會找人。……雖然，找的不是我。")]
		GRACE:
			return [line(GRACE, "我還有五分鐘。你想好再叫我。")]
		WALT:
			return [line(WALT, "慢慢寫。這張我也簽過了，我在這裡等你。")]
	return [line(INES, "還是……明天再來比較好？")]


## at_door 是走到門口又回頭說的話，沒有的話是空的。
static func wakes(who: StringName, fate: DreamRecord.Fate, at_door := false) -> Array[Line]:
	if LateLines.has(who):
		return LateLines.at_door(who, fate) if at_door else LateLines.wakes(who, fate)
	if at_door:
		if who != GRACE:
			return []
		if fate != DreamRecord.Fate.RETURNED:
			# 她已經不認得你了。
			return [
				line(GRACE, "這裡就你一個人顧？"),
				line(KEEPER, "……嗯。"),
				line(GRACE, "辛苦了。我先走了。"),
			]
		return [
			line(GRACE, "燈這麼暗，我到現在都沒看清楚你的臉。"),
			line(GRACE, "……你在這裡，還習慣嗎？"),
			line(KEEPER, "……嗯。"),
			line(GRACE, "那就好。我先走了。"),
		]
	var said: Dictionary[StringName, Callable] = {
		PAUL: _paul_wakes, THEO: _theo_wakes, GRACE: _grace_wakes, WALT: _walt_wakes
	}
	return said.get(who, _ines_wakes).call(fate)


## 三選一的卡片上，清除和歸還之後他會怎樣。只說發生什麼，不說好壞。
static func after(who: StringName, fate: DreamRecord.Fate) -> String:
	var said := {
		INES: ["不會再怕。也想不起在怕什麼。", "每天都記得。不敢再值夜班。"],
		PAUL: ["業績第一。不知道自己為什麼一直說很亮。", "只說實話。一支也賣不掉，後來辭職了。"],
		THEO: ["不再難過，也不再生氣。忘了那是他爸爸。", "每天難過一次。還是坐下來陪他等。"],
		GRACE: ["部門保住了。想不起第一個名字是誰。", "新的名單，她寫了自己的名字。"],
		WALT: ["一覺到天亮。想不起站牌那裡誰在等。", "每晚都要回答：那個孩子呢？"],
	}
	var words: Array = LateLines.after(who) if LateLines.has(who) else said.get(who, said[INES])
	return "" if words.is_empty() else words[0 if fate == DreamRecord.Fate.CLEARED else 1]


## 王停下來時，他說出那樣東西是怎麼來的。這時候還沒決定去留。
## 每個人說的都是同一晚，但是他們自己不知道。
static func truth(who: StringName) -> Array[Line]:
	if LateLines.has(who):
		return LateLines.truth(who)
	match who:
		PAUL:
			return [
				line(PAUL, "有一天，我賣掉四支。三支是我媽買的。"),
				line(PAUL, "第四支，是快半夜，一個淋濕的人。他問我亮不亮。"),
				line(PAUL, "我說很亮。……其實不太亮。"),
				line(PAUL, "他說剛好，前面有一段路很暗。"),
			]
		THEO:
			return [
				line(THEO, "那晚下大雨，我睡著了。醒來，我爸不見了。"),
				line(THEO, "有個人撐傘送他回來。傘留下了，他要趕末班車。"),
				line(THEO, "我說，明天再謝你。他說，沒關係。"),
			]
		GRACE:
			return [
				line(GRACE, "去年那張，要三個名字。第一個，是我親手帶的。"),
				line(GRACE, "先找他，因為他不會吵。"),
				line(GRACE, "他說沒關係，今晚去哥哥家住。"),
				line(GRACE, "外套忘在公司。我想，明天再拿給他。"),
			]
		WALT:
			return [
				line(WALT, "末班車。有個人在後面追，一直揮手。"),
				line(WALT, "我太太說等他，連票都先幫他買了。我說，明天還有車。"),
				line(WALT, "隔天看報紙，那條路上出事了。"),
				line(WALT, "……他沒有走到。"),
			]
	return [
		line(INES, "他說不要再打了，我就真的沒有再打。"),
		line(INES, "……再打一次，是不是就有人接了？"),
		line(INES, "他一定是來問我，那天為什麼跑得那麼慢。"),
	]


static func _paul_first() -> Array[Array]:
	var met: Array[Line] = [
		line(PAUL, "晚安，打擾了。這裡是賣燈的嗎？"),
		line(KEEPER, "不是。收夢的。"),
		line(PAUL, "還以為遇到同行，我賣手電筒的。你那盞燈，好眼熟。"),
		line(KEEPER, "我醒來它就在了。你看過？"),
		line(PAUL, "像我賣掉的一支。……不會，那支沒這麼亮。"),
	]
	var dream: Array[Line] = [
		line(KEEPER, "這麼晚還在跑？"),
		line(PAUL, "白天賣不掉，晚上睡不著。"),
		line(PAUL, "我夢到一條走廊，兩邊都是門。我一扇一扇敲，每個人都要退貨。"),
		line(KEEPER, "不亮？"),
		line(PAUL, "我都說很亮。……退就退吧，是我不對。"),
	]
	var pawn: Array[Line] = [
		line(PAUL, "可是有一個人，一直沒有來退。"),
		line(KEEPER, "那不是很好？"),
		line(PAUL, "我本來也這樣想。……我怕他是來不了。"),
		line(KEEPER, "押一樣東西。我進去找找看。"),
		line(PAUL, "那就這支。賣剩的，別嫌棄。"),
	]
	return [met, dream, pawn]


static func _theo_first() -> Array[Array]:
	var met: Array[Line] = [
		line(THEO, "我不能待太久。我爸睡著，我才敢睡。"),
		line(KEEPER, "你在照顧他？"),
		line(THEO, "嗯。他記性不好了。今天早上，他叫我先生。"),
	]
	var dream: Array[Line] = [
		line(KEEPER, "那你夢到什麼？"),
		line(THEO, "夢到回家。大家都很客氣，問我找誰。"),
		line(KEEPER, "你怎麼說？"),
		line(THEO, "我說，走錯了。"),
	]
	var pawn: Array[Line] = [
		line(KEEPER, "押一樣東西，我進去看看。"),
		line(THEO, "那就這把傘。有人借我爸的，我一直沒還。"),
		line(KEEPER, "誰借的？"),
		line(THEO, "我沒有問他名字。……夢裡，每個房間都有這把傘。"),
		line(KEEPER, "坐吧。你爸醒之前，讓你回去。"),
	]
	return [met, dream, pawn]


static func _grace_first() -> Array[Array]:
	var met: Array[Line] = [
		line(GRACE, "要預約嗎？不用？那我說重點。"),
		line(KEEPER, "妳說。"),
		line(GRACE, "明天要交一張裁員名單，我來寫。我三天沒睡好了。"),
	]
	var dream: Array[Line] = [
		line(KEEPER, "夢到什麼？"),
		line(GRACE, "開會。我一念名單，大家都轉過來看我。我才發現，我沒穿衣服。"),
		line(KEEPER, "沒有東西可以遮？"),
		line(GRACE, "有張空椅子，掛著一件綠色的外套。……我不敢拿。"),
	]
	var pawn: Array[Line] = [
		line(KEEPER, "誰的外套？"),
		line(GRACE, "以前帶的新人。他叫——", &"ring"),
		line(GRACE, "……你不接嗎？"),
		line(KEEPER, "接什麼？"),
		line(GRACE, "……算了。外套我帶來了，押這個。"),
		line(KEEPER, "好。坐吧，不會太久。"),
	]
	return [met, dream, pawn]


static func _walt_first() -> Array[Array]:
	var met: Array[Line] = [
		line(WALT, "又是你。"),
		line(KEEPER, "……我們見過嗎？"),
		line(WALT, "你上次也這麼說。"),
		line(KEEPER, "上次是什麼時候？"),
		line(WALT, "退休以後，每天都一樣。我分不清楚了。"),
	]
	var dream: Array[Line] = [
		line(KEEPER, "夢也一樣？"),
		line(WALT, "一樣。開末班車，開到終點，一睜眼又在發車。"),
		line(KEEPER, "不能停下來？"),
		line(WALT, "停不下來。我太太在站牌等，我每一圈都從她面前開過去。"),
	]
	var pawn: Array[Line] = [
		line(WALT, "她年初走了。……票是她買的，押這張吧。"),
		line(KEEPER, "還沒剪過。"),
		line(WALT, "嗯。要搭的人，沒有上車。"),
		line(WALT, "……電話，你還是不接。", &"ring"),
		line(KEEPER, "沒有在響。你先睡吧。"),
		line(WALT, "好。到站叫我。"),
	]
	return [met, dream, pawn]


## 掌櫃先接了別人的單子。
static func busy(who: StringName) -> Array[Line]:
	if LateLines.has(who):
		return LateLines.busy(who)
	if who == THEO:
		return [line(THEO, "你先忙。我爸睡得沉，還有一點時間。")]
	if who == GRACE:
		return [line(GRACE, "你先忙。我站著改一下名單。")]
	if who == WALT:
		return [line(WALT, "你先忙。你上次也是先忙別的。")]
	return [line(PAUL, "你先忙。站著等，我習慣了。")]


static func _paul_wakes(fate: DreamRecord.Fate) -> Array[Line]:
	match fate:
		DreamRecord.Fate.CLEARED, DreamRecord.Fate.SCATTERED:
			return [
				line(PAUL, "天快亮了。笑了一整晚，臉居然不酸。"),
				line(PAUL, "這支手電筒是誰的？先放你這吧。"),
				line(PAUL, "今天一定賣得掉。我媽不用再偷偷跟我買了。"),
				line(PAUL, "……我為什麼一直想說，很亮？"),
			]
		DreamRecord.Fate.KEPT:
			return [
				line(KEEPER, "這個夢，我先保管。手電筒也是。"),
				line(PAUL, "好。今天可以一路笑到下班了。"),
				line(PAUL, "……怪了，臉怎麼放不下來。"),
			]
	return [
		line(PAUL, "燈還是暗了。這次我沒有說很亮。"),
		line(PAUL, "我媽也在夢裡。我跟她說，我賣的手電筒，其實不太亮。"),
		line(KEEPER, "她怎麼說？"),
		line(PAUL, "她說，我知道啊。"),
		line(PAUL, "我等一下就去辭職。"),
		line(PAUL, "這支給你。不太亮，走慢一點。"),
	]


static func _theo_wakes(fate: DreamRecord.Fate) -> Array[Line]:
	match fate:
		DreamRecord.Fate.CLEARED, DreamRecord.Fate.SCATTERED:
			return [
				line(THEO, "睡得真好。醒來沒有難過。"),
				line(THEO, "這把傘是誰的？放你這吧。"),
				line(THEO, "我得回去了。家裡有個老人要照顧。"),
				line(KEEPER, "……是你爸爸嗎？"),
				line(THEO, "不是吧。他說，他兒子等一下就回來。"),
			]
		DreamRecord.Fate.KEPT:
			return [
				line(KEEPER, "這個夢，我先保管。傘也是。"),
				line(THEO, "好。家裡那位老先生問我是誰，我就說，我是來照顧他的。"),
				line(THEO, "……咦，你剛剛有叫我嗎？"),
			]
	return [
		line(THEO, "他還是問我，你找誰。我說，我找我爸。"),
		line(THEO, "他想了很久，說，我兒子等一下就回來，你坐。"),
		line(THEO, "我又難過了一次。……還是坐下來，陪他等。"),
		line(THEO, "傘給你。這次，不要再淋濕了。"),
	]


static func _grace_wakes(fate: DreamRecord.Fate) -> Array[Line]:
	match fate:
		DreamRecord.Fate.CLEARED, DreamRecord.Fate.SCATTERED:
			return [
				line(GRACE, "好了？比我預估的快。"),
				line(GRACE, "這件外套是誰忘的？口袋裡有鑰匙，他會回來拿吧。"),
				line(GRACE, "部門保得住，剩下二十個人都能留。我想到怎麼寫了。"),
				line(GRACE, "第一個名字……算了，想不起來。"),
			]
		DreamRecord.Fate.KEPT:
			return [
				line(KEEPER, "外套我先收著。鑰匙也是。"),
				line(GRACE, "好。下一份有六個人，今天就簽得完。"),
				line(GRACE, "六點能下班了。我以前都在忙什麼？"),
			]
	return [
		line(GRACE, "我把外套穿上了。袖子好長，我都忘了他那麼高。"),
		line(GRACE, "新的名單，我重寫了。"),
		line(GRACE, "總要有一個名字。……我寫我自己的。"),
		line(GRACE, "外套放你這。鑰匙在口袋裡。"),
	]


static func _walt_wakes(fate: DreamRecord.Fate) -> Array[Line]:
	match fate:
		DreamRecord.Fate.CLEARED, DreamRecord.Fate.SCATTERED:
			return [
				line(WALT, "真的天亮了。下午還要去接孫子放學。"),
				line(WALT, "口袋裡怎麼有一疊舊車票？幫我丟了吧。"),
				line(WALT, "這張沒剪過。……站牌那裡，是不是有人在等？"),
			]
		DreamRecord.Fate.KEPT:
			return [
				line(KEEPER, "票先放我這。"),
				line(WALT, "好。每一站我都還背得出來。"),
				line(WALT, "……她都在哪一站上車？"),
			]
	return [
		line(WALT, "我把車停下來了。門一開，她就在那裡。"),
		line(WALT, "她上車第一句話是，那個孩子呢？"),
		line(WALT, "我答不出來。明天晚上，她還會再問一次。"),
		line(WALT, "票給你。沒剪過的，還可以搭一次。"),
	]


## 從架上還回去的，本人不會再來，東西放在門口，附一張紙條；人剛好在櫃台前就自己說。
## is_late 是押滿三晚才還，他已經認不出那是什麼。
static func sent_back(who: StringName, is_late := false, is_here := false) -> Array[Line]:
	var said := wakes(who, DreamRecord.Fate.RETURNED)[-1].text.trim_prefix("……")
	var thing := Commission.thing_of(who)
	if is_late:
		said = "%s是我的嗎？我不太記得了。先放你這吧。" % thing
	if is_here:
		return [line(who, said)]
	return [
		line(NONE, "夢還回去了，%s也一起還了。過了一會兒，它又回到門口，附著一張紙條。" % thing),
		line(NONE, "「%s」" % said),
	]


static func _ines_first() -> Array[Array]:
	var met: Array[Line] = [
		line(INES, "不好意思……我明明躺下來睡了。這裡是哪裡？"),
		line(KEEPER, "收夢的鋪子。睡不好的人，會走到這裡。……紙條上寫的。"),
		line(INES, "……難怪。我快一年沒睡好了。"),
		line(INES, "你的臉，我怎麼看不清楚？"),
		line(KEEPER, "燈太暗了吧。"),
	]
	var phone_rings: Array[Line] = [
		line(KEEPER, "夢到什麼？"),
		line(INES, "有個人提著燈，要來跟我說話。……我不敢聽。"),
		line(INES, "……你的電話在響。", &"ring"),
		line(KEEPER, "有嗎？我沒聽到。"),
		line(INES, "停了，七聲。……我現在聽到電話都會數。"),
		line(KEEPER, "每次都是七聲？"),
		line(INES, "嗯。然後就安靜了。"),
	]
	var pawn: Array[Line] = [
		line(KEEPER, "押一樣東西，我進去聽聽他要說什麼。"),
		line(INES, "那押這雙鞋。夜班燈暗，我穿紅的，病人才找得到我。"),
		line(KEEPER, "坐吧。睡著就好。"),
		line(INES, "……你看到他，幫我跟他說聲對不起。"),
	]
	return [met, phone_rings, pawn]


static func _ines_wakes(fate: DreamRecord.Fate) -> Array[Line]:
	match fate:
		DreamRecord.Fate.CLEARED, DreamRecord.Fate.SCATTERED:
			return [
				line(INES, "咦，天快亮了。我好像睡得很好。"),
				line(INES, "這雙紅鞋好漂亮。是誰的？"),
				line(KEEPER, "客人留下來的。"),
			]
		DreamRecord.Fate.KEPT:
			return [
				line(KEEPER, "這個夢，我先保管。鞋子也是。"),
				line(INES, "那就好。我終於可以專心上班了。"),
				line(INES, "……奇怪，腳變得好輕。"),
			]
	return [
		line(INES, "我又看到那條走廊了。這次，我走到底了。"),
		line(INES, "他跟我說話了。……他沒有問我，為什麼跑得那麼慢。"),
		line(INES, "鞋子不用還我了。走夜路穿紅的，人家才找得到你。"),
	]


## Ines 前四晚的回訪。第五晚以後是其他人，在 LateLines.visit()。
static func visit(night: int, fate: DreamRecord.Fate) -> Array[Line]:
	if night == 4:
		if fate == DreamRecord.Fate.RETURNED:
			# 押滿三晚才還，已經補不回來。
			return sent_back(INES, true, true)
		# 她站在櫃台前時把夢打散，說的就是那時候的話。
		if fate == DreamRecord.Fate.KEPT:
			return _ines_branded()
		return [
			line(INES, "咦，我怎麼站在這裡？"),
			line(INES, "這雙紅鞋是誰的？不是我的。先放你這吧。"),
			line(KEEPER, "好。路上小心。"),
		]
	return _ines_second(fate) if night == 2 else _ines_third(fate)


## 押滿三晚。她是第一個聽到電話的人，現在聽不到了。
static func _ines_branded() -> Array[Line]:
	return [
		line(INES, "昨晚走了三位。我寫完紀錄，就去吃早餐了。"),
		line(KEEPER, "你以前數過，我的電話響七聲。", &"ring"),
		line(INES, "電話？……沒有在響啊。"),
		line(NONE, "她不會再跑了。「貼背追擊」也不再回頭。"),
	]


static func _ines_third(fate: DreamRecord.Fate) -> Array[Line]:
	match fate:
		DreamRecord.Fate.CLEARED, DreamRecord.Fate.SCATTERED:
			return [
				line(INES, "今天有人送花來，說謝謝我陪過他弟弟。"),
				line(INES, "我想了很久，想不起是哪一位。"),
				line(INES, "他一直哭。……他在哭什麼呢？"),
			]
		DreamRecord.Fate.KEPT:
			return [
				line(INES, "同事說，我最近走路都沒有聲音。"),
				line(INES, "呼叫鈴響了好久，我才想起來要過去。"),
				line(NONE, "你收著的那個夢，她的名字快看不清楚了。過了今晚，就還不回原來的樣子。"),
			]
	return [
		line(INES, "白天的病房很亮。不穿紅的，也找得到我。"),
		line(INES, "有人按鈴，我還是會用跑的。"),
		line(INES, "……晚上的班，我還是不敢去。"),
	]


static func _ines_second(fate: DreamRecord.Fate) -> Array[Line]:
	match fate:
		DreamRecord.Fate.CLEARED, DreamRecord.Fate.SCATTERED:
			return [
				line(INES, "昨晚走了一位病人。大家都在哭。"),
				line(INES, "我在想，晚餐要吃什麼。"),
				line(INES, "你的電話修好了？今天沒有響。", &"ring"),
			]
		DreamRecord.Fate.KEPT:
			return [
				line(INES, "昨晚呼叫鈴響了，我用走的過去。"),
				line(INES, "以前我都是用跑的。"),
				line(INES, "……你的電話還在響喔。", &"ring"),
				line(KEEPER, "……我沒聽到。"),
			]
	return [
		line(INES, "我調去白天班了。可是晚上一睡著，又走到這裡來。"),
		line(INES, "……你的電話還在響喔。", &"ring"),
		line(KEEPER, "……我沒聽到。"),
	]


static func phone(count: int) -> Array[Line]:
	if Story.night >= 10:
		return [line(KEEPER, "……剛剛響了八聲。")]
	var said: Array[String] = [
		"電話？沒有在響。",
		"老東西了，擺著好看而已。",
		"線早就剪斷了。……應該吧。",
	]
	return [line(KEEPER, said[count % said.size()])]


static func woke(is_main: bool) -> Array[Line]:
	if is_main:
		return [line(KEEPER, "……被趕出來了。客人還在睡，再進去一次。")]
	return [line(KEEPER, "……被趕出來了。門還開著，再進去一次。")]


static func taken() -> Array[Line]:
	return [line(KEEPER, "客人已經睡著了，在諮詢室。")]


static func old_tickets() -> Array[Line]:
	return [line(KEEPER, "這些都是舊的。不想露面的客人，會把單子釘在這裡。")]


## 架子、木箱還沒有東西的時候。
static func empty(what: StringName) -> Array[Line]:
	if what == &"shelf":
		return [line(KEEPER, "十二格，都是空的。擦得很乾淨。")]
	return [line(KEEPER, "木箱是空的。夢裡撿到的東西會放在這裡。")]


static func bench() -> Array[Line]:
	return [line(KEEPER, "改造台。工具都在，還有一盞拆下來的車燈。")]


static func ledger() -> Array[Line]:
	return [line(KEEPER, "帳本。今晚這一頁是空的，前面幾頁撕掉了。")]


static func seat() -> Array[Line]:
	return [line(KEEPER, "客人睡著的時候，夢會從旁邊裂開。")]


## 夢裡聽得到客人的聲音。
static func bark(who: StringName, moment: StringName) -> String:
	var barks := {
		INES: {
			&"start": "這不是回病房的路。",
			&"first_pack": "鞋子……又少一隻。",
			&"guard": "門後面，有人在等我。",
			&"me": "……這件大衣，我好像穿過。",
			&"arena": "快點。快點。快點。",
			&"enraged": "呼叫鈴在響。我聽到了。",
		},
		PAUL: {
			&"start": "您好，打擾一下。……這條走廊怎麼這麼長。",
			&"first_pack": "很亮。……我說很亮，就是很亮。",
			&"guard": "這扇門我敲過了。裡面的人說，要退貨。",
			&"arena": "笑。笑。笑。不要停。",
			&"enraged": "不要暗。暗了，他們就看到了。",
		},
		THEO: {
			&"start": "爸，我回來了。……爸？",
			&"first_pack": "便條是我寫的。字怎麼越來越少。",
			&"guard": "這扇門後面，是我的房間。",
			&"arena": "站在那裡的應該是我。你是誰？",
			&"enraged": "我是你兒子。我是你兒子。",
		},
		GRACE: {
			&"start": "這是公司。牆呢？",
			&"first_pack": "不要看我。繼續做你們的事。",
			&"guard": "他的位子在最裡面。",
			&"arena": "念到名字的，站起來。",
			&"enraged": "第一個名字……我念不出來。",
		},
		WALT: {
			&"start": "發車。這是今天最後一班。",
			&"first_pack": "後面的，往裡面站。",
			&"guard": "終點到了。都下車吧。",
			&"again": "……咦。我剛剛不是開完了嗎？",
			&"ticket": "這張沒剪過。我每張都剪的。",
			&"arena": "你坐了我的位子。……你昨天也坐這裡。",
			&"enraged": "明天。明天再說。明天還有車。",
		},
	}
	return LateLines.bark(who, moment) if LateLines.has(who) else barks.get(who, {}).get(moment, "")


static func all_scenes() -> Array:
	var found: Array = [woke(true), woke(false), taken(), old_tickets(), busy(PAUL), busy(THEO)]
	found += [busy(GRACE), busy(WALT)]
	found += opening() + [empty(&"shelf"), empty(&"chest"), bench(), ledger(), seat()]
	for who: StringName in Commission.MAINS:
		found += first(who) + [waits(who), truth(who), sent_back(who)]
		found.append(wakes(who, DreamRecord.Fate.KEPT, true))
		for fate: DreamRecord.Fate in DreamRecord.Fate.values():
			found.append(wakes(who, fate))
	for fate: DreamRecord.Fate in DreamRecord.Fate.values():
		found += [visit(2, fate), visit(3, fate), visit(4, fate)]
	for index: int in 3:
		found.append(phone(index))
	return found + LateLines.all_scenes()
