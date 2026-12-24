class_name StoryLines
extends RefCounted
## 所有對話。每段的字數不超過 80 字，由自動檢查把關。

const KEEPER := &"keeper"
const INES := &"ines"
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
		line(NONE, "桌上留了一張紙條：「有人敲門就開。其他的，之後再說。」"),
	]


static func ines_first() -> Array[Line]:
	return [
		line(INES, "還開著嗎？我剛下夜班。"),
		line(INES, "我一直夢到走廊。有人在等我，我跑不動。"),
		line(INES, "……你的電話在響。", &"ring"),
		line(KEEPER, "有嗎？我沒聽到。"),
		line(INES, "這雙紅鞋，我丟掉三次了。夢裡它都還在。"),
		line(KEEPER, "坐吧。剩下的交給我。"),
	]


static func ines_waits() -> Array[Line]:
	return [line(INES, "還是……明天再來比較好？")]


static func ines_wakes(fate: DreamRecord.Fate) -> Array[Line]:
	match fate:
		DreamRecord.Fate.CLEARED:
			return [
				line(INES, "咦，天快亮了。我好像睡得很好。"),
				line(INES, "我剛剛……是來找你做什麼的？"),
				line(KEEPER, "沒什麼。路上小心。"),
			]
		DreamRecord.Fate.KEPT:
			return [
				line(KEEPER, "這個夢，我先保管。"),
				line(INES, "那就好。我終於可以專心上班了。"),
				line(INES, "……奇怪，腳變得好輕。"),
			]
	return [
		line(INES, "我又看到那條走廊了。這次，我走到底了。"),
		line(INES, "還是會怕。我想先坐一下再走。"),
		line(KEEPER, "椅子一直都在。"),
	]


## 第二晚她又來了，看得出變化。
static func ines_second(fate: DreamRecord.Fate) -> Array[Line]:
	match fate:
		DreamRecord.Fate.CLEARED:
			return [
				line(INES, "昨晚走了一位病人。大家都在哭。"),
				line(INES, "我在想，晚餐要吃什麼。"),
				line(INES, "……你的電話還在響喔。", &"ring"),
				line(KEEPER, "你聽錯了。"),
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
		line(INES, "有趕上喔。她握著我的手。"),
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
		return [line(KEEPER, "……被趕出來了。她還在睡，再進去一次。")]
	return [line(KEEPER, "……被趕出來了。門還開著，再進去一次。")]


static func taken(is_main: bool) -> Array[Line]:
	if is_main:
		return [line(KEEPER, "她已經睡著了，在諮詢室。")]
	return [line(KEEPER, "手上這張先做完。門開在諮詢室。")]


static func old_tickets() -> Array[Line]:
	return [line(KEEPER, "這些都是舊的。不想露面的客人，會把單子釘在這裡。")]


static func empty_shelf() -> Array[Line]:
	return [line(KEEPER, "十二格，都是空的。擦得很乾淨。")]


static func bench() -> Array[Line]:
	return [line(KEEPER, "改造台。工具都在，我還不會用。")]


static func seat() -> Array[Line]:
	return [line(KEEPER, "客人睡著的時候，夢會從旁邊裂開。")]


## 夢裡聽得到客人的聲音。
static func bark(moment: StringName) -> String:
	var barks := {
		&"start": "這不是回病房的路。",
		&"first_pack": "鞋子……又少一隻。",
		&"guard": "門後面，有人在等我。",
		&"arena": "快點。快點。快點。",
		&"enraged": "呼叫鈴在響。我聽到了。",
		&"boss_down": "……追著我的，是我自己的腳步。",
	}
	return barks.get(moment, "")


static func all_scenes() -> Array:
	var found: Array = [woke(true), woke(false), taken(true), taken(false)]
	found += [old_tickets(), ines_waits()]
	found += [opening(), ines_first(), empty_shelf(), bench(), seat()]
	for fate: DreamRecord.Fate in DreamRecord.Fate.values():
		found.append(ines_wakes(fate))
		found.append(ines_second(fate))
	for index: int in 3:
		found.append(phone(index))
	return found
