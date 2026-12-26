class_name ComicWords
extends RefCounted
## 漫畫裡的字。誰說的靠尾巴指，怎麼說靠框的形狀和字的大小，不寫名牌。

## SAY 平常說話；WEAK 病人，線細、會抖；VOW 她答應的那一句，字重；
## SHOUT 喊；WHISPER 夢裡小聲說，黑底；SLIP 貼在頁上的紙條；VOICE 她在講這件事，沒有框；
## BLOT 有人說了，但是被墨塗掉，看不到說什麼。
enum Kind { SAY, WEAK, VOW, SHOUT, WHISPER, SLIP, VOICE, BLOT }

const PAPER := Color(0.96, 0.92, 0.83)
const PALE := Color(0.87, 0.92, 0.95)
const INK := Color(0.06, 0.04, 0.08)
const SOFT_INK := Color(0.2, 0.24, 0.32)
const LIGHT := Color(0.97, 0.91, 0.82)
const NIGHT := Color(0.03, 0.02, 0.05, 0.94)
## 一秒說幾個字。
const SPEED: Dictionary[Kind, float] = {
	Kind.SAY: 24.0, Kind.WEAK: 11.0, Kind.VOW: 16.0, Kind.SHOUT: 999.0,
	Kind.WHISPER: 12.0, Kind.SLIP: 999.0, Kind.VOICE: 8.0, Kind.BLOT: 9.0,
}
const ROUND := 2.7
const HEAVY: Font = preload("res://art/fonts/GenRyuMin2TW-H.otf")


## 說完要幾秒。
static func length_of(text: String, kind: Kind) -> float:
	return text.length() / SPEED[kind]


## at 是框的中心，tip 是尾巴指到哪裡（Vector2.ZERO 就沒有尾巴）。
static func say(
	on: CanvasItem, text: String, kind: Kind, at: Vector2, tip: Vector2, font_size: int,
	age: float, clock: float
) -> void:
	if age < 0.0:
		return
	var font := HEAVY if kind in [Kind.VOW, Kind.SHOUT] else ThemeDB.fallback_font
	var lines := text.split("\n")
	var size := _size_of(lines, font, font_size)
	# 先彈出來一點點再站好。
	var into := clampf(age / 0.14, 0.0, 1.0)
	var grow := 1.0 + 0.1 * sin(into * PI) - 0.14 * (1.0 - into)
	if kind == Kind.SHOUT:
		grow = 1.0 + 0.5 * pow(1.0 - into, 2.0)
		at += Vector2(sin(clock * 61.0), cos(clock * 53.0)) * (0.5 + 1.6 * exp(-age * 3.0))
	on.draw_set_transform(at, 0.0, Vector2.ONE * grow)
	_paint_frame(on, kind, size, (tip - at) if tip != Vector2.ZERO else Vector2.ZERO, into, clock)
	var tint := INK
	if kind == Kind.WEAK:
		tint = SOFT_INK
	elif kind in [Kind.WHISPER, Kind.VOICE]:
		tint = LIGHT
	var spoken := int(age * SPEED[kind]) + 1
	if kind == Kind.BLOT:
		_blot(on, size, clampf(age * SPEED[kind] / text.length(), 0.0, 1.0))
	else:
		_write(on, lines, font, font_size, spoken, Color(tint, into), kind == Kind.VOICE)
	on.draw_set_transform(Vector2.ZERO)


## 大的狀聲字，照著方向歪、一出來就撞到位。
static func boom(
	on: CanvasItem, text: String, at: Vector2, font_size: int, tilt: float, age: float,
	tint: Color, rim: Color
) -> void:
	if age < 0.0:
		return
	var into := clampf(age / 0.12, 0.0, 1.0)
	var size := Vector2.ONE * (1.0 + 0.7 * pow(1.0 - into, 2.0))
	on.draw_set_transform_matrix(Transform2D(tilt, size, -0.18, at))
	var wide := HEAVY.get_string_size(text, 0, -1, font_size).x
	var spot := Vector2(-wide * 0.5, font_size * 0.36)
	var left := HORIZONTAL_ALIGNMENT_LEFT
	on.draw_string_outline(HEAVY, spot, text, left, -1, font_size, 7, Color(rim, rim.a * into))
	on.draw_string(HEAVY, spot, text, left, -1, font_size, Color(tint, tint.a * into))
	on.draw_set_transform(Vector2.ZERO)


## 電話聲：一個字，拖著一條越來越細的尾巴往下掉。
static func ring(
	on: CanvasItem, text: String, at: Vector2, length: float, age: float, clock: float,
	fade: float
) -> void:
	if age < 0.0:
		return
	var grown := length * (1.0 - pow(1.0 - clampf(age / 0.5, 0.0, 1.0), 2.0))
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for index: int in 15:
		var part := index / 14.0
		var wave := 2.4 * sin(part * 11.0 - clock * 16.0) * exp(-age * 1.3) * part
		var spot := at + Vector2(wave, 16.0 + grown * part)
		var half := 2.3 * (1.0 - part) + 0.25
		left.append(spot - Vector2(half, 0))
		right.append(spot + Vector2(half, 0))
	right.reverse()
	var tail := left + right
	if grown > 2.0:
		var line := tail.duplicate()
		line.append(tail[0])
		on.draw_polyline(line, Color(INK, fade), 3.0, true)
		on.draw_colored_polygon(tail, Color(LIGHT, fade))
		on.draw_polyline(line, Color(LIGHT, fade), 0.6, true)
	boom(on, text, at, 24, -0.06, age, Color(LIGHT, fade), Color(INK, fade))


## 從四周往中間衝的線，緊張的時候才用。每秒換十二次，像手畫的。
static func rush(on: CanvasItem, middle: Vector2, hole: float, tint: Color, clock: float) -> void:
	var beat := int(clock * 12.0)
	for index: int in 72:
		var angle := TAU * (index + ComicPanel.luck(index, beat * 0.37)) / 72.0
		var way := Vector2.from_angle(angle)
		var start := hole * (1.0 + 0.7 * ComicPanel.luck(index, beat * 0.71 + 3.0))
		var side := way.orthogonal() * (3.0 + 9.0 * ComicPanel.luck(index, 5.0 + beat))
		var tip := middle + way * start
		var end := middle + way * 760.0
		on.draw_colored_polygon(PackedVector2Array([tip, end + side, end - side]), tint)
		# 多邊形的邊沒有反鋸齒，再描一次。
		on.draw_line(tip, end + side, tint, 0.6, true)
		on.draw_line(tip, end - side, tint, 0.6, true)


static func _size_of(lines: PackedStringArray, font: Font, font_size: int) -> Vector2:
	var wide := 0.0
	for line: String in lines:
		wide = maxf(wide, _wide(line, font, font_size))
	return Vector2(wide, lines.size() * font_size * 1.32)


## 一筆一筆塗過去，字只露出一點邊。
static func _blot(on: CanvasItem, size: Vector2, part: float) -> void:
	for row: int in 4:
		var y := lerpf(-0.34, 0.34, row / 3.0) * size.y
		var line := PackedVector2Array()
		for index: int in 22:
			var along := index / 21.0
			if along > part:
				break
			var off := (ComicPanel.luck(index, row + 1.0) - 0.5) * size.y * 0.3
			line.append(Vector2((along - 0.5) * size.x * 1.04, y + off))
		if line.size() > 1:
			on.draw_polyline(line, INK, size.y * 0.3, true)


## 句尾的逗號右邊是空的，置中時不算那半格。
static func _wide(line: String, font: Font, font_size: int) -> float:
	var full := font.get_string_size(line, 0, -1, font_size).x
	return full - (font_size * 0.55 if line.right(1) == "，" else 0.0)


static func _write(
	on: CanvasItem, lines: PackedStringArray, font: Font, font_size: int, spoken: int,
	tint: Color, has_rim: bool
) -> void:
	var step := font_size * 1.32
	var y := -step * (lines.size() - 1) * 0.5 + font_size * 0.36
	for line: String in lines:
		var shown := line.left(maxi(spoken, 0))
		var at := Vector2(-_wide(line, font, font_size) * 0.5, y)
		var left := HORIZONTAL_ALIGNMENT_LEFT
		if has_rim:
			on.draw_string_outline(font, at, shown, left, -1, font_size, 6, Color(INK, tint.a))
		on.draw_string(font, at, shown, left, -1, font_size, tint)
		spoken -= line.length()
		y += step


static func _paint_frame(
	on: CanvasItem, kind: Kind, size: Vector2, tip: Vector2, fade: float, clock: float
) -> void:
	match kind:
		Kind.VOICE:
			return
		Kind.SLIP:
			var area := Rect2(-size * 0.5, size).grow_individual(9, 2, 9, 3)
			on.draw_rect(Rect2(area.position + Vector2(1.5, 2), area.size), Color(INK, 0.45 * fade))
			on.draw_rect(area, Color(PAPER, fade))
			on.draw_rect(Rect2(area.position, Vector2(3, area.size.y)), Color(0.66, 0.42, 0.18, fade))
			return
	var shape := _burst(size, clock) if kind == Kind.SHOUT else _bubble(size, kind, clock)
	if tip != Vector2.ZERO:
		shape = _with_tail(shape, tip, 5.0 if kind == Kind.WEAK else 7.0)
	var fill := PAPER
	var rim := INK
	var width := 1.7
	match kind:
		Kind.WEAK:
			fill = PALE
			rim = SOFT_INK
			width = 0.9
		Kind.WHISPER:
			fill = NIGHT
			rim = Color(LIGHT, 0.55)
			width = 0.8
		Kind.VOW:
			width = 2.4
		Kind.SHOUT:
			width = 3.0
	on.draw_colored_polygon(shape, Color(fill, fill.a * fade))
	var line := shape.duplicate()
	line.append(shape[0])
	line.append(shape[1])
	on.draw_polyline(line, Color(rim, rim.a * fade), width, true)


## 手畫的圓框：比橢圓方一點，邊有一點點不平。病人的會慢慢抖。
static func _bubble(size: Vector2, kind: Kind, clock: float) -> PackedVector2Array:
	var reach := size * 0.5 * 1.2 + Vector2(8, 5)
	var beat := floorf(clock * 6.0) if kind == Kind.WEAK else 0.0
	var rough := 0.7 if kind == Kind.WEAK else 0.35
	var shape := PackedVector2Array()
	for index: int in 56:
		var way := Vector2.from_angle(TAU * index / 56.0)
		var at := Vector2(
			signf(way.x) * pow(absf(way.x), 2.0 / ROUND), signf(way.y) * pow(absf(way.y), 2.0 / ROUND)
		) * reach
		shape.append(at + way * rough * (ComicPanel.luck(index, beat) * 2.0 - 1.0))
	return shape


## 喊的框：一圈尖角，每秒換八次。
static func _burst(size: Vector2, clock: float) -> PackedVector2Array:
	var reach := size * 0.5 * 1.28 + Vector2(10, 7)
	var beat := floorf(clock * 8.0)
	var shape := PackedVector2Array()
	for index: int in 52:
		var way := Vector2.from_angle(TAU * (index + 0.5) / 52.0)
		var out := 1.0
		if index % 2 == 1:
			out = 1.2 + 0.3 * ComicPanel.luck(index, 2.0) + 0.06 * ComicPanel.luck(index, beat)
		shape.append(way * reach * out)
	return shape


## 尾巴彎一點點，越往嘴邊越細。
static func _with_tail(shape: PackedVector2Array, tip: Vector2, wide: float) -> PackedVector2Array:
	var side := tip.normalized().orthogonal()
	var bow := tip * 0.55 + side * tip.length() * 0.1
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for index: int in 9:
		var part := index / 8.0
		var at := Vector2.ZERO.lerp(bow, part).lerp(bow.lerp(tip, part), part)
		left.append(at + side * wide * (1.0 - part))
		if index < 8:
			right.append(at - side * wide * (1.0 - part))
	right.reverse()
	var joined := Geometry2D.merge_polygons(shape, left + right)
	var best := shape
	for each: PackedVector2Array in joined:
		if not Geometry2D.is_polygon_clockwise(each) and each.size() > best.size():
			best = each
	return best
