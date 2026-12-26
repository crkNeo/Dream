class_name EndLines
extends RefCounted
## 第九晚重看那一晚、第十晚門口、三個結局的台詞。

const ME := StoryLines.KEEPER
const NONE := StoryLines.NONE
const BROTHER := &"brother"
## 他按掉電話之後想的。
const HUNG_UP := "他說今晚要來。他有鑰匙，自己會進來。"
## 她跑到的時候。
const TOO_LATE := "還是晚了。"
## 他蹲下來說的那一句，這次聽得到了。
const FIRST_WORD := "妳先喘口氣。不急。"
## 那一晚，主角對每個人說的話。前五句當時聽不到，最後才說得出來。
const SPOKEN: Dictionary[StringName, String] = {
	&"ines": "妳先喘口氣。不急。",
	&"paul": "夠亮了。我看得到路。",
	&"theo": "傘先給伯伯撐。",
	&"grace": "沒關係，我哥家很近。",
	&"walt": "對不起，剛剛罵你。",
	&"mara": "先去看妳媽。花我明天拿。",
	&"oscar": "中了分你一半。",
	&"lena": "我有燈。",
}
## 放在桌上時，送的人說的話。
const GIVEN: Dictionary[StringName, String] = {
	&"ines": "七通。我每一通都記得。",
	&"paul": "你說夠亮了。……你有走到吧？",
	&"theo": "你說傘先給我爸撐。他還記得要還你。",
	&"grace": "你說沒關係，你哥家很近。我一直記得。",
	&"walt": "你跟我說對不起。……是我沒停車。",
	&"mara": "睡不好的那個人，好點了嗎？",
	&"oscar": "一半是你的。我說真的。",
	&"lena": "那盞燈，有人去修了。",
}
## 第十晚那條路上，記得的人做完那晚沒做的事。
const WAITING: Dictionary[StringName, String] = {
	&"ines": "我用走的。……這次來得及。",
	&"paul": "這支是新的。我試過了，真的很亮。",
	&"theo": "一起撐吧。我爸說，你家在前面。",
	&"grace": "下雨了，穿上再走。",
	&"walt": "上車嗎？我可以等。",
	&"mara": "花包好了。你不是說明天拿嗎？",
	&"oscar": "開獎了。我幫你留著。",
	&"lena": "燈修好了。你看得到路嗎？",
	&"former": "你先走。我開慢一點。",
}


## 第十晚門口的最後一段：放下燈，和打下去。
const HOME: Array = [
	BROTHER, "……是你啊。",
	BROTHER, "我看著它響。我那時候醒著。",
	BROTHER, "那通電話，你要跟我說什麼？",
	ME, "我快到了。鑰匙忘了帶。",
	NONE, "（他說不出話。你從口袋裡，把鑰匙拿出來。）",
	ME, "現在有了。你先睡，不用等我。",
]
const WRONG_DOOR: Array = [
	NONE, "電話停了。門開了一條縫。",
	BROTHER, "不好意思，你找誰？",
	ME, "……沒事，走錯了。早點睡。",
	NONE, "他關上門。門口的燈，他沒有關。",
]


static func at_the_door(is_spared: bool) -> Array[StoryLines.Line]:
	return LateLines.talk(HOME if is_spared else WRONG_DOOR)


## 第十晚：第一次聽到電話。
static func eighth() -> Array[StoryLines.Line]:
	var ring := StoryLines.line(ME, "……電話在響。", &"ring")
	return [ring, StoryLines.line(NONE, "七聲之後，沒有停。第八聲。", &"ring")]


## 第九晚：前任掌櫃走了以後。
static func shoes() -> Array[StoryLines.Line]:
	return LateLines.talk([
		NONE, "牆角那雙紅鞋，下面的灰塵上，一樣的鞋印不只一雙。",
		NONE, "這雙鞋，不是第一次放在這裡。你伸手去拿。",
	])


## 第九晚，當票上的字。
static func pen(is_signed: bool) -> Array[StoryLines.Line]:
	if is_signed:
		return LateLines.talk([NONE, "名字寫完了。會的招式，一個一個想不起來。"])
	return LateLines.talk([NONE, "你把筆放下。空格還在那裡。"])


## 第九晚，從 Ines 的眼睛看那一晚。
static func ward() -> Array[StoryLines.Line]:
	return LateLines.talk([
		NONE, "一間很暗的病房。有人拉著她的袖子。",
		&"ines", "你哥是不是睡了？我再打一次。",
		ME, "不要再打了。我哥好不容易睡著。",
		&"ines", "……好。我不打了。",
	])


## 天亮之後的字，照每個夢最後的狀態有多有少。
static func home_cards() -> Array[String]:
	var found: Array[String] = ["天亮了。那條路上，沒有鋪子。"]
	if Story.records.any(
		func(one: DreamRecord) -> bool: return one.fate == DreamRecord.Fate.KEPT
	):
		found.append("押在架上的夢，自己回到主人那裡。")
	if Story.records.any(func(one: DreamRecord) -> bool:
			return one.is_main and one.fate == DreamRecord.Fate.CLEARED):
		found.append("忘掉的人，還是會做那個夢。\n只是最遠的地方，不再有一點光走過來。")
	if Story.fate_of(&"former") == DreamRecord.Fate.RETURNED:
		found.append("早上，有個陌生人來按門鈴。\n帽子拿在手上。")
	found.append("哥哥每晚 23:50 還是會醒來，看一下手機。")
	found.append("他沒有辦法原諒自己按掉那通電話。\n可是他知道，你要說什麼了。")
	return found


static func keeper_cards() -> Array[String]:
	return [
		"那天晚上，他睡得很熟。",
		"幾年後，他結了婚，有了小孩。",
		"小孩指著舊照片問：「旁邊這個人是誰？」",
		"他想了一下。\n「不認識。」",
		"有一天半夜，23:50，他醒過來，看著手機。\n不知道自己在等什麼。",
		"鋪子的電話不再響了。窗外也沒有人。",
		"門鈴響。\n「請坐。」",
	]


static func all_scenes() -> Array:
	return [
		ward(), eighth(), shoes(), pen(true), pen(false), at_the_door(true), at_the_door(false),
	]
