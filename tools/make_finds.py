"""夢裡隨機事件的數值，寫成 data/finds.tres。

用法：python tools/make_finds.py
強化的名字和數字在這裡改，不要直接改 .tres。負的就是當掉的，寫法在 run_boon.gd 的 LESS。
"""

from pathlib import Path

OUT = Path(__file__).resolve().parent.parent / "data" / "finds.tres"
# 和天賦樹五個方向同樣的顏色。
FEAR, DESIRE, REPEAT = (0.68, 0.52, 1.0), (1.0, 0.58, 0.72), (1.0, 0.80, 0.42)
OMEN, WAKE = (0.42, 0.90, 0.80), (0.55, 0.74, 1.0)
# 凍住的夢：打倒裡面那隻才有，所以沒有代價。大約是一個半中點。
FROZEN = [
    ("fear", "還在怕", FEAR, {"fear": 0.2, "fear_damage": 0.3}),
    ("desire", "還捨不得", DESIRE, {"desire": 35, "spell": 0.15}),
    ("repeat", "停不下來", REPEAT, {"speed": 0.1, "cooldown": 0.12}),
    ("omen", "先看到了", OMEN, {"crit_rate": 1.0, "crit_damage": 0.3}),
    ("wake", "還不想醒", WAKE, {"sleep": 30, "tough": 0.08}),
]
# 沒有人的櫃台：拿一樣，當掉一樣。拿到的比上面多，代價也看得到。
DEALS = [
    ("nerve", "多一點膽子", WAKE, {"damage": 0.4, "sleep": -20}),
    ("still", "少走一點路", REPEAT, {"cooldown": 0.2, "move": -0.1}),
    ("ending", "先看到結局", OMEN, {"crit_rate": 1.4, "crit_damage": 0.4, "tough": -0.15}),
    ("kindness", "別人的好意", DESIRE, {"desire": 55, "desire_time": 1, "speed": -0.08}),
    ("nightmare", "別人的噩夢", FEAR, {"fear": 0.3, "fear_damage": 0.4, "sleep": -20}),
    ("heavy", "重一點的燈", WAKE, {"melee": 0.6, "cooldown": -0.2}),
    ("hurry", "趕時間", REPEAT, {"speed": 0.15, "move": 0.08, "tough": -0.15}),
]
LENT = ["again", "fear", "love", "burst"]


def boon(row: tuple) -> str:
    name, title, tint, stats = row
    listed = ", ".join(f'&"{key}": {float(value)}' for key, value in stats.items())
    return (
        f'[sub_resource type="Resource" id="{name}"]\nscript = ExtResource("1_boon")\n'
        f'id = &"{name}"\ntitle = "{title}"\ntint = Color({tint[0]}, {tint[1]}, {tint[2]}, 1)\n'
        f"stats = Dictionary[StringName, float]({{{listed}}})\n"
    )


def main() -> None:
    def listed(rows: list) -> str:
        inside = ", ".join(f'SubResource("{row[0]}")' for row in rows)
        return f'Array[ExtResource("1_boon")]([{inside}])'

    lent = "".join(
        f'[ext_resource type="Resource" path="res://data/supports/{name}.tres" id="s_{name}"]\n'
        for name in LENT
    )
    gems = ", ".join(f'ExtResource("s_{name}")' for name in LENT)
    OUT.write_text(
        '[gd_resource type="Resource" script_class="FindRules" format=3]\n\n'
        '[ext_resource type="Script" path="res://scripts/topdown/run_boon.gd" id="1_boon"]\n'
        '[ext_resource type="Script" path="res://scripts/topdown/find_rules.gd" id="2_rules"]\n'
        '[ext_resource type="Script" path="res://scripts/skills/support_data.gd" id="3_gem"]\n'
        + lent + "\n" + "\n".join(boon(row) for row in FROZEN + DEALS)
        + '\n[resource]\nscript = ExtResource("2_rules")\n'
        f"frozen = {listed(FROZEN)}\ndeals = {listed(DEALS)}\n"
        f'lent = Array[ExtResource("3_gem")]([{gems}])\n',
        encoding="utf-8", newline="\n",
    )
    print(f"{len(FROZEN) + len(DEALS)} 種強化")


if __name__ == "__main__":
    main()
