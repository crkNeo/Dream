class_name StoryLines
extends RefCounted
## 所有對話。每段的字數不超過 80 字，由自動檢查把關。

const KEEPER := &"keeper"
const INES := &"ines"
const PAUL := &"paul"
const THEO := &"theo"
const GRACE := &"grace"
## 電話每晚響幾聲。那一晚 Ines 打了七次；之後每晚，哥哥也讓它響七聲才掛。
const RINGS := 7
## 旁白沒有立繪。
const NONE := &""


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


static func opening() -> Array[Line]:
	return [
		line(NONE, "簽名是我的字。抵押品那一欄，是空的。"),
		line(NONE, "桌上留了一張紙條：「有人敲門就開。車我不開了。其他的，之後再說。」"),
	]


## 主線的客人第一次來。
static func first(who: StringName) -> Array[Line]:
	match who:
		PAUL:
			return _paul_first()
		THEO:
			return _theo_first()
		GRACE:
			return _grace_first()
	return _ines_first()


## 說過了，還沒簽。
static func waits(who: StringName) -> Array[Line]:
	match who:
		PAUL:
			return [line(PAUL, "不急。等人開門，我很會。")]
		THEO:
			return [line(THEO, "我不能待太久。他醒了會找人。……雖然，找的不是我。")]
		GRACE:
			return [line(GRACE, "我還有五分鐘。你想好再叫我。")]
	return [line(INES, "還是……明天再來比較好？")]


## at_door 是走到門口又回頭說的話，沒有的話是空的。
static func wakes(who: StringName, fate: DreamRecord.Fate, at_door := false) -> Array[Line]:
	if at_door:
		if who != GRACE:
			return []
		return [
			line(GRACE, "你在這裡，還習慣嗎？"),
			line(KEEPER, "……嗯。"),
			line(GRACE, "那就好。我先走了。"),
		]
	match who:
		PAUL:
			return _paul_wakes(fate)
		THEO:
			return _theo_wakes(fate)
		GRACE:
			return _grace_wakes(fate)
	return _ines_wakes(fate)


## 三選一的卡片上，清除和歸還之後他會怎樣。只說發生什麼，不說好壞。
static func after(who: StringName, fate: DreamRecord.Fate) -> String:
	var said := {
		INES: ["不會再怕。也想不起在怕什麼。", "還會再夢到。但走得到底了。"],
		PAUL: ["不會再怕暗。也想不起為什麼非賣掉不可。", "還會再夢到。但不會再說很亮。"],
		THEO: ["不會再難過。也想不起家裡那個人是誰。", "還會再夢到。但會坐下來等他。"],
		GRACE: ["開會時不再低頭。也想不起第一個名字是誰。", "還會再夢到。但會先找他們談。"],
	}
	return said.get(who, said[INES])[0 if fate == DreamRecord.Fate.CLEARED else 1]


## 帶著夢回來，他說出那樣東西是怎麼來的。這時候還沒決定去留。
## 每個人說的都是同一晚，但是他們自己不知道。
static func truth(who: StringName) -> Array[Line]:
	match who:
		PAUL:
			return [
				line(PAUL, "那天沒開張，只有我媽又買了三支。"),
				line(PAUL, "快半夜，有個淋濕的人問我，這支亮不亮。"),
				line(PAUL, "我笑著說，很亮。不亮明天來換。"),
				line(PAUL, "其實不太亮。……他一直沒有來換。"),
				line(PAUL, "我想當面跟他說，不好意思。"),
			]
		THEO:
			return [
				line(THEO, "那晚下大雨，我太累，睡著了。醒來，我爸不見了。"),
				line(THEO, "有個人撐傘送他回來，傘也留下了。他要趕末班車。"),
				line(THEO, "我說，明天再謝你。"),
				line(THEO, "他忘了我是誰，卻每天問，那孩子來拿傘了沒。"),
			]
		GRACE:
			return [
				line(GRACE, "那時我剛升主管，要交三個名字。"),
				line(GRACE, "第一個是我親手帶的。先找他，因為他不會吵。"),
				line(GRACE, "他說沒關係，今晚去哥哥家住。"),
				line(GRACE, "外套忘在椅子上。我想，明天再拿給他。"),
			]
	return [
		line(INES, "有一晚，有個病人請我幫他打電話給家人。"),
		line(INES, "我打了七次。沒有人接。"),
		line(INES, "呼叫鈴響了，我穿著這雙鞋跑回去。……還是晚了。"),
		line(INES, "我連他的臉，都想不起來了。"),
	]


static func _paul_first() -> Array[Line]:
	return [
		line(PAUL, "門開著，我還是想敲。……你那盞燈，有點眼熟。"),
		line(KEEPER, "前任留下來的。"),
		line(PAUL, "夢裡我在賣手電筒。我說很亮，它就變暗。他們都要退貨。"),
		line(PAUL, "只有一個人沒來。我每晚都在找他。"),
		line(KEEPER, "坐吧。進去看看。"),
	]


static func _theo_first() -> Array[Line]:
	return [
		line(THEO, "不好意思，這麼晚。鄰居幫我看著我爸。"),
		line(THEO, "我夢到回家。大家很客氣，問我找誰。"),
		line(KEEPER, "你怎麼說？"),
		line(THEO, "我說，走錯了。"),
		line(THEO, "這把傘不是我的。夢裡每個房間都有一把。"),
		line(KEEPER, "坐吧。他醒之前，會讓你回去。"),
	]


static func _grace_first() -> Array[Line]:
	return [
		line(GRACE, "要預約嗎？不用？我說重點。"),
		line(GRACE, "我夢到開會。名單一念，大家都轉過來看我。"),
		line(GRACE, "我沒穿衣服。椅背上有件外套，我不敢拿。"),
		line(KEEPER, "誰的？"),
		line(GRACE, "以前帶的新人。他叫——", &"ring"),
		line(GRACE, "……你不接嗎？"),
		line(KEEPER, "接什麼？"),
	]


## 掌櫃先接了別人的單子。
static func busy(who: StringName) -> Array[Line]:
	if who == THEO:
		return [line(THEO, "你先忙。我爸睡得沉，還有一點時間。")]
	if who == GRACE:
		return [line(GRACE, "你先忙。我站著改一下名單。")]
	return [line(PAUL, "你先忙。站著等，我習慣了。")]


static func _paul_wakes(fate: DreamRecord.Fate) -> Array[Line]:
	match fate:
		DreamRecord.Fate.CLEARED, DreamRecord.Fate.SCATTERED:
			return [
				line(PAUL, "天快亮了。臉好輕。"),
				line(PAUL, "這支手電筒是誰的？不太亮。……先放你這吧。"),
				line(PAUL, "貨的價錢我都背得出來。就是想不起來，為什麼非賣掉不可。"),
			]
		DreamRecord.Fate.KEPT:
			return [
				line(KEEPER, "這個夢，我先保管。手電筒也是。"),
				line(PAUL, "好。今天可以一路笑到下班了。"),
				line(PAUL, "……怪了，我怎麼一直在說，很亮。"),
			]
	return [
		line(PAUL, "燈還是暗了。這次我沒有說很亮。"),
		line(PAUL, "我跟我媽說，那支手電筒其實不太亮。"),
		line(KEEPER, "她怎麼說？"),
		line(PAUL, "她說，她知道啊。"),
		line(PAUL, "這支給你，跟那晚賣掉的一樣。暗的時候，走慢一點。"),
	]


static func _theo_wakes(fate: DreamRecord.Fate) -> Array[Line]:
	match fate:
		DreamRecord.Fate.CLEARED, DreamRecord.Fate.SCATTERED:
			return [
				line(THEO, "睡得真好。好久沒有這麼不難過了。"),
				line(THEO, "這把傘是誰的？放你這吧。"),
				line(THEO, "我得回去了。家裡有個老人要照顧。"),
			]
		DreamRecord.Fate.KEPT:
			return [
				line(KEEPER, "這個夢，我先保管。傘也是。"),
				line(THEO, "好。等一下他問我是誰，我不會再生氣了。"),
				line(THEO, "……咦，你剛剛有叫我嗎？"),
			]
	return [
		line(THEO, "他還是問我，你找誰。我說，我找我爸。"),
		line(THEO, "他想了很久，說，我兒子等一下就回來，你坐。"),
		line(THEO, "我就坐下來，跟他一起等了。"),
		line(THEO, "傘給你。哪天那個孩子來了，幫我還他。"),
	]


static func _grace_wakes(fate: DreamRecord.Fate) -> Array[Line]:
	match fate:
		DreamRecord.Fate.CLEARED, DreamRecord.Fate.SCATTERED:
			return [
				line(GRACE, "好了？比我預估的快。"),
				line(GRACE, "這件外套是誰忘的？口袋裡有鑰匙，他會回來拿吧。"),
				line(GRACE, "我週五還要交一份名單。照順序填，不難。"),
			]
		DreamRecord.Fate.KEPT:
			return [
				line(KEEPER, "這個夢，我先保管。外套和口袋裡的鑰匙也是。"),
				line(GRACE, "好。下一份有六個人，今天就簽得完。"),
				line(GRACE, "六點能下班了。我以前都在忙什麼？"),
			]
	return [
		line(GRACE, "我把外套穿上了。袖子好長，我都忘了他那麼高。"),
		line(GRACE, "新的名單先不交。我一個一個去找他們談。"),
		line(GRACE, "我會照他留的緊急聯絡人，寫一封信。"),
		line(GRACE, "外套放你這。鑰匙在口袋裡。"),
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
		line(NONE, "夢還回去了。過了一會兒，門口多了%s，和一張紙條。" % thing),
		line(NONE, "「%s」" % said),
	]


static func _ines_first() -> Array[Line]:
	return [
		line(INES, "我剛下班。……我怎麼走到這裡的？"),
		line(INES, "我一直夢到走廊。有人在等我，我跑不動。"),
		line(INES, "……你的電話在響。", &"ring"),
		line(KEEPER, "有嗎？我沒聽到。"),
		line(INES, "七聲。我數過了。"),
		line(INES, "這雙紅鞋，我丟了三次。夢裡都還在。"),
		line(KEEPER, "坐吧。"),
	]


static func _ines_wakes(fate: DreamRecord.Fate) -> Array[Line]:
	match fate:
		DreamRecord.Fate.CLEARED, DreamRecord.Fate.SCATTERED:
			return [
				line(INES, "咦，天快亮了。我好像睡得很好。"),
				line(INES, "這雙紅鞋是誰的？不是我的。先放你這吧。"),
				line(KEEPER, "好。路上小心。"),
			]
		DreamRecord.Fate.KEPT:
			return [
				line(KEEPER, "這個夢，我先保管。鞋子也是。"),
				line(INES, "那就好。我終於可以專心上班了。"),
				line(INES, "……奇怪，腳變得好輕。"),
			]
	return [
		line(INES, "我又看到那條走廊了。這次，我走到底了。"),
		line(INES, "他坐在那裡，叫我先喘口氣。"),
		line(INES, "這雙鞋給你。趕路的時候，也先喘口氣。"),
	]


## 熟客又來了，看得出變化。目前寫到第四晚的烙印。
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
		line(NONE, "她不會再跑了。那一招，也不再回頭。"),
	]


static func _ines_third(fate: DreamRecord.Fate) -> Array[Line]:
	match fate:
		DreamRecord.Fate.CLEARED, DreamRecord.Fate.SCATTERED:
			return [
				line(INES, "今天有人送花來，說謝謝我救了他。"),
				line(INES, "我想了很久，想不起他是誰。"),
				line(INES, "他一直哭。……他在哭什麼呢？"),
			]
		DreamRecord.Fate.KEPT:
			return [
				line(INES, "同事說，我最近走路都沒有聲音。"),
				line(INES, "呼叫鈴響了好久，我才想起來要過去。"),
				line(NONE, "你收著的那個夢，她的名字快看不清楚了。過了今晚，就還不回原來的樣子。"),
			]
	return [
		line(INES, "昨晚又夢到了。我在護理站打電話。"),
		line(INES, "這次有人接。他說，他馬上來。"),
		line(INES, "……然後我就睡到天亮了。"),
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
				line(KEEPER, "你聽錯了。"),
			]
	return [
		line(INES, "昨晚又夢到了。我坐下來喘口氣，才繼續跑。"),
		line(INES, "有趕上喔。他說，沒關係。"),
		line(INES, "……你的電話還在響喔。", &"ring"),
		line(KEEPER, "你聽錯了。"),
	]


static func phone(count: int) -> Array[Line]:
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


## 架子、木箱還沒有東西，和牆上的東西拿下來的時候。
static func empty(what: StringName) -> Array[Line]:
	if what == &"things":
		return [line(NONE, "客人留下的東西，你從牆上拿下來。很順手，像用了很久。")]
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
			&"arena": "快點。快點。快點。",
			&"enraged": "呼叫鈴在響。我聽到了。",
			&"boss_down": "……追著我的，是我自己的腳步。",
		},
		PAUL: {
			&"start": "您好，打擾一下。……這條走廊怎麼這麼長。",
			&"first_pack": "很亮。……我說很亮，就是很亮。",
			&"guard": "這扇門我敲過了。裡面的人說，要退貨。",
			&"arena": "笑。笑。笑。不要停。",
			&"enraged": "不要暗。暗了，他們就看到了。",
			&"boss_down": "……只有他，一直沒有來退。",
		},
		THEO: {
			&"start": "爸，我回來了。……爸？",
			&"first_pack": "便條是我寫的。字怎麼越來越少。",
			&"guard": "這扇門後面，是我的房間。",
			&"arena": "站在那裡的應該是我。你是誰？",
			&"enraged": "我是你兒子。我是你兒子。",
			&"boss_down": "……沒關係。認不得也沒關係。",
		},
		GRACE: {
			&"start": "這是公司。牆呢？",
			&"first_pack": "不要看我。繼續做你們的事。",
			&"guard": "他的位子在最裡面。",
			&"arena": "念到名字的，站起來。",
			&"enraged": "第一個名字……我念不出來。",
			&"boss_down": "……外套還在。椅子也推好了。",
		},
	}
	return barks.get(who, {}).get(moment, "")


static func all_scenes() -> Array:
	var found: Array = [woke(true), woke(false), taken(), old_tickets(), busy(PAUL), busy(THEO)]
	found.append(busy(GRACE))
	found += [opening(), empty(&"shelf"), empty(&"chest"), empty(&"things"), bench(), ledger(), seat()]
	for who: StringName in Commission.MAINS:
		found += [first(who), waits(who), truth(who), sent_back(who)]
		found.append(wakes(who, DreamRecord.Fate.KEPT, true))
		for fate: DreamRecord.Fate in DreamRecord.Fate.values():
			found.append(wakes(who, fate))
	for fate: DreamRecord.Fate in DreamRecord.Fate.values():
		found += [visit(2, fate), visit(3, fate), visit(4, fate)]
	for index: int in 3:
		found.append(phone(index))
	return found
