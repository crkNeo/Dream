class_name LateLines
extends RefCounted
## 第五晚以後的回訪、第六到第十晚和三個結局的台詞。每段一樣不超過 80 字。
## 第六晚起，主角聽得到自己的聲音；第九晚起，才說得出「哥」。

const MARA := &"mara"
const OSCAR := &"oscar"
const LENA := &"lena"
const FORMER := &"former"
const BROTHER := &"brother"
const ME := StoryLines.KEEPER
const NONE := StoryLines.NONE
## 前五晚都聽不見，這是第一次。只用這一次。
const HEARD := "（你開口。這次，你聽見了。）"
## 不用選清除或收押的人：打下去就是不還。
const NO_CHOICE: Array[StringName] = [MARA, FORMER]
## 王停下來之後，主角說的話和客人的回答。第六晚起聽得到。
const TALKS: Dictionary[StringName, Array] = {
	MARA: [NONE, HEARD, ME, "先去看妳媽。花我明天拿。", MARA, "……睡不好的那個人，好點了嗎？"],
	OSCAR: [ME, "中了分你一半。", OSCAR, "……你說真的？"],
	LENA: [ME, "妳先下來，不要摔到。", LENA, "那你怎麼辦？", ME, "我有燈。"],
	FORMER: [ME, "現在不痛了。", NONE, "（他把帽子按在臉上，很久沒有說話。）"],
}
## 熟客後來怎麼了：還回去的、忘記的、烙印的。只有熟客會烙印。
const VISITS: Dictionary[StringName, Array] = {
	&"paul": [
		[
			&"paul", "我辭職了。昨天是最後一天，一支都沒賣掉。",
			&"paul", "我媽說，晚上會幫我留燈。",
			&"paul", "……你那盞，還夠亮嗎？",
			ME, "夠亮了。",
		],
		[
			&"paul", "業績第一！獎盃是一支手電筒，金的。",
			&"paul", "每個客人都說很亮。只有我不敢打開。",
			ME, "為什麼？",
			&"paul", "……不知道。就是不敢。",
		],
	],
	&"theo": [
		[
			&"theo", "今天下雨，我爸一直站在門口。",
			&"theo", "他說，那個年輕人沒有傘，怎麼還沒走到。",
			&"theo", "我陪他站了一下。",
		],
		[
			&"theo", "我最近睡得很好，也很有耐心。",
			&"theo", "鄰居說我是孝子。……我跟她說，我是請來的。",
		],
		[
			&"theo", "家裡那位老先生很乖，今天吃了兩碗。",
			&"theo", "他叫我兒子。我說，您認錯人了。",
			NONE, "他說得很客氣。「耳語迷魂」以後也會叫錯名字。",
		],
	],
	&"grace": [
		[
			&"grace", "我今天去領了自己的紙箱。原來這麼輕。",
			&"grace", "我在他的抽屜裡找到地址。是他哥哥家。",
			&"grace", "我還沒有想好，要怎麼說第一句。",
			ME, "就說，他那天是要去找他的。",
		],
		[
			&"grace", "我升職了。每次寫名單，第一格我都空著。",
			&"grace", "系統不讓我空。我就填，查無此人。",
		],
	],
	&"walt": [
		[
			&"walt", "我太太昨晚在夢裡又問我，那個孩子呢？",
			&"walt", "我說，還在路上。她說，那你開慢一點。",
			ME, "……跟她說，他快到了。",
		],
		[
			&"walt", "今天接孫子，我在站牌坐到天黑。他問我在等誰。",
			&"walt", "我說，等你啊。……好像不是。",
		],
		[
			&"walt", "退休了，每一站我都還背得出來。",
			&"walt", "有一站，我會停久一點。沒有人上車。",
			NONE, "他不記得在等誰了。「公車折返」會把路上的人都帶走。",
		],
	],
}


## 一串「誰、說什麼」變成對話。
static func talk(words: Array) -> Array[StoryLines.Line]:
	var found: Array[StoryLines.Line] = []
	for index: int in range(0, words.size(), 2):
		found.append(StoryLines.line(words[index] as StringName, words[index + 1] as String))
	return found


## 第六晚以後的客人，台詞在這個檔案。
static func has(who: StringName) -> bool:
	return Commission.PLANS.keys().find(who) >= 5


## 選完之後，在夢裡走到他面前說的話。最後一句是兩條路分開的地方。
static func farewell(who: StringName, is_spared: bool) -> Array[StoryLines.Line]:
	if who == BROTHER:
		return EndLines.at_the_door(is_spared)
	if has(who):
		return talk(TALKS[who] + [who, leftover(who, is_spared)])
	return talk([
		NONE, _unheard(who), who, StoryLines.REPLIES[who],
		who, StoryLines.LEFTOVERS[who][int(is_spared)],
	])


## 一晚比一晚近一點，第六晚才真的聽見。
static func _unheard(who: StringName) -> String:
	return {
		&"paul": "（你又說了一句。還是聽不見。）",
		&"theo": "（你又說了一句。這次，感覺得到嘴巴在動。）",
		&"grace": "（你又說了一句。像隔著一道牆。）",
		&"walt": "（你又說了一句。差一點，就聽見了。）",
	}.get(who, StoryLines.UNHEARD % TdVerdict.them(who))


## 長的拆成幾段，中間客人會停一下。
static func first(who: StringName) -> Array[Array]:
	match who:
		MARA:
			return [
				talk([
					MARA, "我記得這裡。可是，不記得你。",
					ME, "我是代班的。前面那位，我沒見過。",
					MARA, "那我問你。他收走過我一個夢。",
					ME, "哪一個？",
					MARA, "就是想不起來，才來問的。",
				]),
				talk([
					ME, "少了它，哪裡不對嗎？",
					MARA, "我每星期都包一束薰衣草。沒有人訂，我也不知道要給誰。",
					ME, "包多久了？",
					MARA, "快一年了。",
				]),
				talk([
					MARA, "我想把它拿回去。",
					ME, "應該在架上。我找找看。",
				]),
			]
		OSCAR:
			return [
				talk([
					OSCAR, "先說好，我不報明牌。我自己就是賣彩券的。",
					ME, "我沒有要買。",
					OSCAR, "那就好。……今天我女兒問我，學費是哪裡來的。",
					ME, "你怎麼說？",
					OSCAR, "我說，中獎啊。",
				]),
				talk([
					ME, "那怎麼睡不好？",
					OSCAR, "一睡就夢到開獎。還沒開，牆上已經寫滿了，都是同一組號碼。",
					ME, "夢裡有別人嗎？",
					OSCAR, "門口會先倒下一個影子，過一會兒，人才跌倒。我每次都來不及扶。",
				]),
				talk([
					ME, "押一樣東西，我進去看看那是誰。",
					OSCAR, "那這張。過期的，一直沒丟。",
					ME, "有中嗎？",
					OSCAR, "……沒有啦。過期了嘛。",
				]),
			]
		LENA:
			return [
				talk([
					LENA, "我是修路燈的。……現在不修了，爬不上去。",
					ME, "受傷了？",
					LENA, "沒有。腳一離地，就一直抖。",
				]),
				talk([
					ME, "夢裡也是？",
					LENA, "夢裡那根桿子會一直長。快摸到燈，就掉下去。",
					ME, "有摔到嗎？",
					LENA, "快到就醒了。醒來比摔到難受。",
				]),
				talk([
					LENA, "要押東西吧。這顆燈泡，我每天都帶著。",
					ME, "壞的？",
					LENA, "新的。就是沒換上去。",
					ME, "坐吧。這張椅子很矮。",
				]),
			]
		FORMER:
			return [
				talk([
					FORMER, "你也不鎖門啊。",
					ME, "鎖了，客人進不來。……你是？",
					FORMER, "紙條是我寫的。這位子，我坐過。",
					ME, "紙條背面寫，你不敢開車了。",
					FORMER, "車是不開了。路還是每晚都在。",
				]),
				talk([
					ME, "你收了那麼多夢，沒有收自己的？",
					FORMER, "收不掉。一閉上眼，又在那條路上。",
					ME, "要押在這裡？",
					FORMER, "陪我進去吧。帶最早那盞燈去，那條路，它認得。",
				]),
			]
	return [
		talk([
			BROTHER, "不好意思，這麼晚了。我看燈還亮著。",
			ME, "沒關係。睡不著？",
			BROTHER, "每天十一點五十分，都會醒。",
		]),
		talk([
			BROTHER, "我夢到有個人提著燈，要來我家，一直走不到。",
			ME, "他走到哪裡了？",
			BROTHER, "每天近一點。可是我一開門，外面沒有人。",
		]),
		talk([
			BROTHER, "……你剛剛說，沒關係。可以再說一次嗎？",
			ME, "沒關係。坐吧，這次會走到。",
		]),
	]


static func waits(who: StringName) -> Array[StoryLines.Line]:
	var said: Dictionary[StringName, String] = {
		MARA: "架子最裡面那一格。他都把不想看的放在那裡。",
		OSCAR: "不急。還沒開獎。",
		LENA: "我站著就好。腳踩得到地，比較安心。",
		FORMER: "慢慢來。以前都是我在櫃台裡面等。",
		BROTHER: "我不趕時間。反正回去也睡不著。",
	}
	return talk([who, said[who]])


static func busy(who: StringName) -> Array[StoryLines.Line]:
	var said: Dictionary[StringName, String] = {
		MARA: "你先忙。包好的花，放在水裡可以等。",
		OSCAR: "你先忙。我對一下號碼。……又一樣。",
		LENA: "你先忙。我幫你看看這顆燈泡。……它好好的。",
		FORMER: "先做完手上的。這裡的規矩，我懂。",
		BROTHER: "你先忙。我在這裡坐一下。",
	}
	return talk([who, said[who]])


## 第六晚：罐子在架子最裡面。
static func jar() -> Array[StoryLines.Line]:
	return talk([
		NONE, "架子最裡面，灰塵底下，有一個罐子。標籤上只寫著「先不要還她」。",
		NONE, "蓋子一鬆，整間鋪子都是薰衣草的味道。",
		MARA, "……我認得這個味道。",
	])


## 王停下來的時候說的真相。
static func truth(who: StringName) -> Array[StoryLines.Line]:
	match who:
		MARA:
			return talk([
				MARA, "快打烊的時候，有個年輕人來訂一束薰衣草。",
				MARA, "他說家裡有人睡不好，聞這個會好一點。",
				MARA, "醫院打來，說我媽撐不久了。我手上那束還沒包完。",
				MARA, "我說，等我包完這束。",
			])
		OSCAR:
			return talk([
				OSCAR, "那天下雨，有個人進來買了一張。號碼是別人的生日。",
				OSCAR, "他說身上都濕了，彩券先放我這，明天來拿。",
				OSCAR, "那張中了。寄放的人沒有來。",
				OSCAR, "我拿去給女兒繳學費。她到現在都不知道。",
			])
		LENA:
			return talk([
				LENA, "那天跟搭檔吵架，他先走了，剩我一個人。",
				LENA, "我還是上去了。雨很大，那條路就那一盞燈，一直閃。",
				LENA, "有個人經過，抬頭叫我下來。",
				LENA, "我就下來了。燈沒有修好，整條路都是黑的。",
			])
		FORMER:
			return talk([
				FORMER, "下雨，那條路沒有燈。我趕著去接我女兒。",
				FORMER, "我看到一點光。我以為還很遠。",
				FORMER, "地上只有一支手電筒，還亮著。",
				FORMER, "我問他有沒有怎樣。……他說，好痛。",
			])
	return talk([
		BROTHER, "我按掉以後，真的睡著了。",
		BROTHER, "早上起來，有七通沒接到的。",
		BROTHER, "我打回去。接的人，是護士。",
	])


## 回完話之後，兩條路分開的那一句：先是舉起燈，再來是放下燈。
static func leftover(who: StringName, is_spared: bool) -> String:
	var said: Dictionary[StringName, Array] = {
		MARA: ["……這束是誰訂的？先放著吧。", "我趕上了。她還握著我的手。……我連這個都忘了。"],
		OSCAR: ["……今天是第幾期？我得回去開店。", "他那天也是這樣說的。笑著說的。"],
		LENA: ["……喂，下面那個人。這盞壞了，走慢一點。", "你有燈。……可是那支，根本不太亮。"],
		FORMER: ["……這麼晚了。我得去接我女兒。", "等你走了，我就去找他哥哥。我一直不敢去。"],
	}
	return said[who][int(is_spared)]


static func wakes(who: StringName, fate: DreamRecord.Fate) -> Array[StoryLines.Line]:
	var is_back := fate == DreamRecord.Fate.RETURNED
	var is_kept := fate == DreamRecord.Fate.KEPT
	match who:
		MARA:
			return _mara_wakes(is_back)
		OSCAR:
			return _oscar_wakes(is_back, is_kept)
		LENA:
			return _lena_wakes(is_back, is_kept)
	return _former_wakes(is_back)


static func _mara_wakes(is_back: bool) -> Array[StoryLines.Line]:
	if is_back:
		return talk([
			MARA, "那天，我趕上了。",
			MARA, "叫我先走的那個人，說明天來拿。我包好，等了一個星期。",
			MARA, "店我要收了。聞到花，就想起那天晚上。",
			ME, "以後不包了？",
			MARA, "最後一束，給你。……訂的人，一直沒有來。",
		])
	return talk([
		ME, "……罐子，我先收著。",
		MARA, "什麼罐子？……我是來送花的吧？",
		MARA, "下個月要開第二間店。忙到我媽的忌日，我都忘了。……奇怪，也不難過。",
		MARA, "這束不知道誰訂的，放你這裡。聞了很好睡。",
	])


static func _oscar_wakes(is_back: bool, is_kept: bool) -> Array[StoryLines.Line]:
	if is_back:
		return talk([
			OSCAR, "我回去就跟她說。學費是別人的錢。",
			OSCAR, "店賣了吧。錢，要還給他家裡的人。",
			ME, "你女兒會生氣嗎？",
			OSCAR, "會吧。……可能要很久。",
			OSCAR, "這張是影本。錢我領走了，這張一直不敢丟。給你。",
		])
	if is_kept:
		return talk([
			ME, "這個夢，我先保管。彩券也是。",
			OSCAR, "好。以後不用先知道，輕鬆多了。",
			OSCAR, "……女兒的學費，我那時候是怎麼繳的？",
		])
	return talk([
		OSCAR, "睡得好飽。夢到什麼，一個都想不起來。",
		OSCAR, "我女兒要畢業了。我訂了大桌，全家都去。",
		OSCAR, "這張誰的？過期了，你要就留著。",
	])


static func _lena_wakes(is_back: bool, is_kept: bool) -> Array[StoryLines.Line]:
	if is_back:
		return talk([
			LENA, "我大概不會再上去了。腳一離地，就想到那條路。",
			LENA, "可是那盞要有人修。我寫了單子，位置畫在這裡。",
			LENA, "等一下我打給我搭檔。他不接，我明天再打。",
			LENA, "這顆給你。就是那天沒換上去的。",
		])
	if is_kept:
		return talk([
			ME, "燈泡我收著。",
			LENA, "好。我現在站多高都沒感覺了。",
			LENA, "……搭檔以前都問我怕不怕。我那時候說什麼？",
		])
	return talk([
		LENA, "手不抖了。今天有十盞，我一個人就夠。",
		LENA, "這顆燈泡你留著。我車上還很多。",
		LENA, "路線排好了。……這一段怎麼空著？繞過去好了。",
	])


static func _former_wakes(is_back: bool) -> Array[StoryLines.Line]:
	if is_back:
		return talk([
			FORMER, "最早那盞燈，是用他的手電筒做的。我不知道要還給誰，就掛在這裡。",
			FORMER, "那晚我叫了救護車，就跑了。我去跟他哥哥說，再去警察局。",
			ME, "路上小心。",
			FORMER, "……這句話，應該是我跟你說。",
		])
	return talk([
		FORMER, "雨停了。今天的路很好開。",
		FORMER, "這間店，我以前好像來過。……裝潢沒變啊。",
		NONE, "他戴上帽子，哼著歌走了。",
	])


## 走到門口又回頭說的話。
static func at_door(who: StringName, fate: DreamRecord.Fate) -> Array[StoryLines.Line]:
	if who != LENA:
		return []
	var before := "我對一下地址。……這條路，我每天都經過。"
	if fate != DreamRecord.Fate.RETURNED:
		before = "奇怪。這條路，我每天都經過。"
	return talk([LENA, before, LENA, "這裡沒有店啊。"])


## 客人走了以後，鋪子裡只剩自己。主角一晚一晚把線索接起來，但是不說破。
static func alone(who: StringName) -> Array[StoryLines.Line]:
	var said: Dictionary[StringName, Array] = {
		&"paul": [
			ME, "……那支燈，撐得到他要去的地方嗎？",
		],
		&"theo": [
			ME, "淋得那麼濕，還把傘給了別人。",
			ME, "……那他自己呢？",
		],
		&"grace": [
			ME, "……鑰匙在外套裡。那他怎麼進門？",
		],
		# 他剛說完那條路上出了事。
		&"walt": [
			NONE, "你把桌上那張紙條翻過來。背面還有一行，是同一個人的字。",
			NONE, "「那晚以後，我不敢開車了。女兒都自己搭車回家。」",
		],
		MARA: [
			ME, "「花我明天拿。」……那是我的聲音。",
		],
		OSCAR: [
			NONE, "彩券背面有一行字：「哥，生日快樂。」",
			ME, "……這是我的字。",
		],
		LENA: [ME, "……那我在哪裡？"],
	}
	return talk(said.get(who, []))


## 帳本上那一行：先是清除，再來是歸還。
static func after(who: StringName) -> Array[String]:
	var said: Dictionary[StringName, Array] = {
		MARA: ["店越開越大，每天都笑。媽媽的照片，她以為是上一任老闆。", "全想起來了。把店收了，聞到花就會想起那一晚。"],
		OSCAR: ["女兒畢業了，全家去吃飯。沒有人記得那張彩券。", "把店賣了，錢留著要還。女兒很久沒有跟他說話。"],
		LENA: ["一個晚上修十盞。只有那條路上的那一盞，每次都繞過去。", "再也爬不上去。寫了單子，請別人把那一盞修好。"],
		FORMER: ["忘了那條路，又能開車了。開走的時候在哼歌。", "去找那個人的哥哥，把那天的事說清楚。之後要去警察局。"],
	}
	var found: Array[String] = []
	found.assign(said.get(who, []))
	return found


## 熟客回來。第五晚是 Paul，之後依序是 Theo、Grace、Walt。
static func visit(
	who: StringName, fate: DreamRecord.Fate, is_branded: bool
) -> Array[StoryLines.Line]:
	var is_back := fate == DreamRecord.Fate.RETURNED
	var said: Array = VISITS[who][0 if is_back else 2 if is_branded else 1]
	return talk(said)


static func bark(who: StringName, moment: StringName) -> String:
	var barks := {
		MARA: {
			&"start": "這是我的店。……我不記得有這麼多花。",
			&"first_pack": "名牌都是空的。我明明每一張都寫了。",
			&"guard": "裡面那張桌子上，有一束已經包好了。",
			&"arena": "那雙手，是我的。",
			&"enraged": "還差一條緞帶。包好這束，我就走。",
		},
		OSCAR: {
			&"start": "還沒開獎。……牆上怎麼都寫好了？",
			&"first_pack": "看影子。影子會先到。",
			&"guard": "那張我夾在最裡面。我沒有丟掉。",
			&"arena": "號碼都是這台機器報的。",
			&"enraged": "不用再搖了。每次都一樣。",
		},
		LENA: {
			&"start": "又來了。這根桿子，怎麼沒有頂。",
			&"first_pack": "踩過的板子，不要回頭踩。",
			&"guard": "上面有一盒燈泡，是我放的。",
			&"arena": "不要看下面。……牠過來了。",
			&"enraged": "整條路都起來了。",
		},
		FORMER: {
			&"start": "開慢一點。前面看不清楚。",
			&"first_pack": "那邊有一點光。你看到了嗎？",
			&"guard": "還很遠。……還很遠。",
			&"arena": "我以為還很遠。",
			&"enraged": "我踩了。我真的有踩。",
		},
		BROTHER: {
			&"start": "你走前面。我每次都只能看著你的燈。",
			&"arena": "十一點五十分。……又是十一點五十分。",
			&"enraged": "不要再響了。",
		},
	}
	return barks.get(who, {}).get(moment, "")


## 檢查字數用：這個檔案裡的每一段。
static func all_scenes() -> Array:
	var found: Array = [jar(), alone(&"paul"), alone(&"theo"), alone(&"grace"), alone(&"walt")]
	for who: StringName in [MARA, OSCAR, LENA, FORMER, BROTHER]:
		found += first(who) + [waits(who), busy(who), truth(who), alone(who)]
	for who: StringName in [MARA, OSCAR, LENA, FORMER]:
		for fate: DreamRecord.Fate in DreamRecord.Fate.values():
			found += [wakes(who, fate), at_door(who, fate)]
	for who: StringName in [&"paul", &"theo", &"grace", &"walt"]:
		for fate: DreamRecord.Fate in DreamRecord.Fate.values():
			found.append(visit(who, fate, false))
	found += [talk(VISITS[&"theo"][2]), talk(VISITS[&"walt"][2])]
	return found + EndLines.all_scenes()
