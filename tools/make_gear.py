"""產生 data/gear.tres：底材、詞綴、掉落機率。改這裡的數值，再執行 python tools/make_gear.py。

詞綴照 PoE 分前綴和後綴，各最多 2 條，每條 5 階，每階的數值是一個範圍。
階級越大越好。0 表示那一階不會出。
"""
from pathlib import Path

OUT = Path(__file__).resolve().parents[1] / "data" / "gear.tres"

# 名稱: (標題, 裝在哪, 本身就有的數值, 說明, 傳奇穿上的樣子)
BASES = {
    "wick": ("燈芯", "lantern", {"weapon": 1}, "", ""),
    "pin": ("別針", "coat", {"sleep": 5}, "", ""),
    "lace": ("鞋帶", "shoes", {"move": 0.02}, "", ""),
    "ring": ("戒指", "pocket", {"crit_rate": 0.1}, "", ""),
    "stub": ("票根", "pocket", {"cooldown": 0.02}, "", ""),
    "tooth": ("燒掉的燈泡", "pocket", {"fear_damage": 0.08}, "", ""),
    "night_shoes": ("夜班鞋", "shoes", {"stride": 1}, "每走一格，下一擊多 6%，最多 60%。",
                    "res://art/figures/hero_night.tres"),
    # 口袋的傳奇不換裝。
    # tooth 和 milk_tooth 是存檔用的 id，原本是牙齒，改名不改 id。
    "milk_tooth": ("不太亮的手電筒", "pocket", {"panic_more": 10, "dull": 0.2},
                   "恐慌多 10 層，直接傷害少 20%。", ""),
    "umbrella": ("沒還的黃傘", "pocket", {"love_more": 1, "love_one": 1},
                 "倒戈時間加倍，同時只能有 1 個。", ""),
    "coat": ("別人的外套", "coat", {"stand_in": 1}, "倒戈的敵人替你擋一次攻擊，擋完就回神。",
             "res://art/figures/hero_coat.tres"),
    "uncut": ("沒剪過的車票", "pocket", {"turn_back": 5},
              "每張委託第一次驚醒時，回到 5 秒前。", ""),
    # 主線的傳奇各有兩種：打倒是撿到的，放下燈是客人送的。圖示和樣子一樣，只能有一件。
    "night_shoes_found": ("夜班鞋", "shoes", {"shade": 0.3},
                          "睡意剩三成以下時，大衣的影子\n替你擋一次攻擊，30 秒一次。",
                          "res://art/figures/hero_night.tres"),
    "milk_tooth_gift": ("不太亮的手電筒", "pocket", {"near": 0.12},
                        "身邊 2 格內，直接傷害多 12%，\n更遠的少 12%。", ""),
    "umbrella_gift": ("沒還的黃傘", "pocket", {"cover": 8},
                      "閃避後撐傘 3 秒，擋下正面或\n腳下來的一次攻擊，8 秒一次。", ""),
    "coat_gift": ("別人的外套", "coat", {"bear": 0.5},
                  "受到的傷害，一半分 4 秒慢慢扣，\n揮打打中就少扣一點。",
                  "res://art/figures/hero_coat.tres"),
    "uncut_found": ("沒剪過的車票", "pocket", {"again": 0.6},
                    "每第 4 次揮打，昨天的你\n在旁邊再揮一次，威力 60%。", ""),
    "lavender": ("沒有人拿的薰衣草", "pocket", {"fresh": 0.18},
                 "睡意剩八成以上時，\n造成的傷害多 18%。", ""),
    "lavender_gift": ("明天再拿的薰衣草", "pocket", {"rest": 0.02},
                      "4 秒沒有受傷，\n睡意每秒恢復 2%。", ""),
    "slip": ("過期的彩券", "pocket", {"gamble": 0.7},
             "技能的傷害每次重抽，\n少 45% 到多 70%。", ""),
    "slip_gift": ("分你一半的彩券", "pocket", {"seventh": 5},
                  "每放 5 次技能，\n有 1 次不進冷卻。", ""),
    "spare_bulb": ("沒換上去的燈泡", "pocket", {"charge": 0.9},
                   "每 7 秒亮一次，\n亮的時候下一招傷害多 90%。", ""),
    "spare_bulb_gift": ("留給那盞燈的燈泡", "pocket", {"steady": 0.16},
                        "站著不動 1 秒後，\n傷害多 16%，走動就沒了。", ""),
}
# 同一對傳奇共用的名字，就是先做好的那一件的 id。
PAIRS = {name: name.rsplit("_", 1)[0] if name.endswith(("_gift", "_found")) else name
         for name in list(BASES)[6:]}
GIFTS = {"night_shoes", "uncut", "milk_tooth_gift", "umbrella_gift", "coat_gift",
         "lavender_gift", "slip_gift", "spare_bulb_gift"}
# 圖示的順序：先做的五件排在前面，後來的三件接著。
ICONS = list(BASES)[:11] + ["lavender", "slip", "spare_bulb"]
LIGHT, COAT, SHOES, POCKET = "lantern", "coat", "shoes", "pocket"
ALL = [LIGHT, COAT, SHOES, POCKET]
HURT = [LIGHT, POCKET]
KIND = ([0.06, 0.12, 0.20, 0.28, 0.36], [0.10, 0.18, 0.26, 0.34, 0.42])
SKILL = ([0, 0, 1, 1, 1], [0, 0, 1, 1, 2])

# 名稱: (寫法, 裝在哪, 每階最低, 每階最高)。% 開頭以外的字照抄到畫面上。
PREFIXES = {
    "weapon": ("武器基礎 +%s", [LIGHT], [1, 3, 5, 8, 11], [2, 4, 7, 10, 14]),
    "damage": ("直接傷害 +%s%%", HURT, [0.04, 0.08, 0.13, 0.19, 0.25], [0.06, 0.12, 0.18, 0.24, 0.30]),
    "melee": ("近戰傷害 +%s%%", HURT, *KIND),
    "spell": ("法術傷害 +%s%%", HURT, *KIND),
    "ranged": ("遠攻傷害 +%s%%", HURT, *KIND),
    "fear_damage": ("恐慌傷害 +%s%%", HURT, *KIND),
    "brave": ("膽量 +%s", ALL, [2, 5, 8, 12, 16], [4, 7, 11, 15, 20]),
    "vision": ("想像 +%s", ALL, [2, 5, 8, 12, 16], [4, 7, 11, 15, 20]),
    "tough": ("受到的傷害 -%s%%", [COAT], [0.02, 0.04, 0.06, 0.08, 0.10], [0.03, 0.05, 0.07, 0.09, 0.12]),
    "move": ("移動速度 +%s%%", [SHOES], [0.02, 0.04, 0.06, 0.08, 0.11], [0.03, 0.05, 0.07, 0.10, 0.13]),
    "level_all": ("所有技能等級 +%s", HURT, [0, 0, 0, 1, 1], [0, 0, 0, 1, 1]),
    "level_melee": ("近戰技能等級 +%s", HURT, *SKILL),
    "level_spell": ("法術技能等級 +%s", HURT, *SKILL),
    "level_ranged": ("遠攻技能等級 +%s", HURT, *SKILL),
    "support": ("輔助等級 +%s（效果多 20%%）", HURT, [0, 0, 0, 1, 1], [0, 0, 0, 1, 1]),
}
SUFFIXES = {
    "crit_rate": ("爆擊率增加 %s%%", HURT, [0.10, 0.18, 0.30, 0.45, 0.60], [0.15, 0.25, 0.40, 0.55, 0.70]),
    "crit_damage": ("爆擊傷害 +%s%%", HURT, [0.05, 0.10, 0.15, 0.22, 0.29], [0.08, 0.14, 0.20, 0.27, 0.35]),
    "speed": ("出手速度 +%s%%", [LIGHT, COAT], [0.02, 0.04, 0.06, 0.08, 0.10], [0.03, 0.05, 0.07, 0.09, 0.12]),
    "cooldown": ("技能冷卻 -%s%%", [COAT, POCKET], [0.01, 0.03, 0.05, 0.07, 0.09], [0.02, 0.04, 0.06, 0.08, 0.10]),
    "sleep": ("睡意上限 +%s", [COAT, SHOES, POCKET], [5, 11, 18, 26, 35], [10, 17, 25, 34, 45]),
    "dodge": ("閃避冷卻 -%s%%", [SHOES], [0.04, 0.07, 0.11, 0.16, 0.21], [0.06, 0.10, 0.15, 0.20, 0.25]),
    "calm": ("定力 +%s", ALL, [2, 5, 8, 12, 16], [4, 7, 11, 15, 20]),
}
# 特殊功效，一件最多 1 條。
SPECIAL_PREFIXES = {
    "count": ("當票、燈泡多丟 %s 個", [LIGHT], [0, 0, 1, 1, 1], [0, 0, 1, 1, 1]),
    "blast": ("打倒的敵人 %s%% 機率爆開", HURT, [0.10, 0.13, 0.16, 0.19, 0.22], [0.12, 0.15, 0.18, 0.21, 0.25]),
    "shock": ("受傷時 %s%% 機率震開敵人", [COAT], [0.20, 0.25, 0.29, 0.33, 0.37], [0.24, 0.28, 0.32, 0.36, 0.40]),
    "riposte": ("閃避後 3 秒，傷害 +%s%%", [SHOES], [0.20, 0.25, 0.29, 0.33, 0.37], [0.24, 0.28, 0.32, 0.36, 0.40]),
    "fear": ("攻擊 %s%% 機率疊恐慌", HURT, [0.03, 0.05, 0.07, 0.09, 0.11], [0.04, 0.06, 0.08, 0.10, 0.12]),
    "desire": ("每 100%% 傷害累積 %s 著迷", HURT, [2, 5, 8, 11, 15], [4, 7, 10, 14, 18]),
}
SPECIAL_SUFFIXES = {
    "area": ("鈴、印章、黑影大 %s%%", HURT, [0.10, 0.12, 0.14, 0.16, 0.18], [0.11, 0.13, 0.15, 0.17, 0.20]),
    "drain": ("打倒敵人恢復 %s 睡意", [COAT, POCKET], [2, 2, 3, 4, 5], [2, 3, 4, 5, 6]),
    "free": ("放技能 %s%% 機率不進冷卻", [POCKET], [0.05, 0.06, 0.08, 0.10, 0.12], [0.06, 0.08, 0.10, 0.12, 0.15]),
}
RULES = """bag_size = 24
tier_caps = Array[int]([2, 2, 2, 3, 3, 3, 4, 4, 4, 4])
last_tier = 5
enemy_chance = 0.12
plain_share = 0.35
guard_rare = 0.5
own_shard = 0.5
"""


def floats(values) -> str:
    return "Array[float]([" + ", ".join(str(float(v)) for v in values) + "])"


def main() -> None:
    blocks, bases, affixes, sheets = [], [], [], []
    for name, (title, place, stats, brief, sheet) in BASES.items():
        listed = ", ".join(f'&"{key}": {float(value)}' for key, value in stats.items())
        block = (
            f'[sub_resource type="Resource" id="base_{name}"]\nscript = ExtResource("1_base")\n'
            f'id = &"{name}"\ntitle = "{title}"\nplace = &"{place}"\nicon = {ICONS.index(PAIRS.get(name, name))}\n'
            f"stats = Dictionary[StringName, float]({{{listed}}})\n"
        )
        if brief:
            block += f'brief = "{brief}"\nis_legend = true\n'
            block += f'pair = &"{PAIRS[name]}"\nis_gift = {str(name in GIFTS).lower()}\n'
        if sheet:
            if sheet not in sheets:
                sheets.append(sheet)
            block += f'sheet = ExtResource("sheet_{sheets.index(sheet) + 1}")\n'
        blocks.append(block)
        bases.append(f"base_{name}")
    for table, is_prefix, is_special in (
        (PREFIXES, True, False), (SPECIAL_PREFIXES, True, True),
        (SUFFIXES, False, False), (SPECIAL_SUFFIXES, False, True),
    ):
        for name, (text, places, lows, tops) in table.items():
            assert len(lows) == len(tops) == 5 and all(a <= b for a, b in zip(lows, tops)), name
            listed = ", ".join(f'&"{place}"' for place in places)
            blocks.append(
                f'[sub_resource type="Resource" id="affix_{name}"]\nscript = ExtResource("2_affix")\n'
                f'id = &"{name}"\ntext = "{text}"\nplaces = Array[StringName]([{listed}])\n'
                f"is_prefix = {str(is_prefix).lower()}\nis_special = {str(is_special).lower()}\n"
                f"lows = {floats(lows)}\ntops = {floats(tops)}\n"
            )
            affixes.append(f"affix_{name}")
    ext = "".join(
        f'[ext_resource type="Resource" path="{path}" id="sheet_{n + 1}"]\n' for n, path in enumerate(sheets)
    )
    refs = lambda names: ", ".join(f'SubResource("{name}")' for name in names)
    OUT.write_text(
        f'[gd_resource type="Resource" script_class="GearRules" load_steps={len(blocks) + len(sheets) + 4}'
        ' format=3]\n\n[ext_resource type="Script" path="res://scripts/story/gear_base.gd" id="1_base"]\n'
        '[ext_resource type="Script" path="res://scripts/story/affix_data.gd" id="2_affix"]\n'
        '[ext_resource type="Script" path="res://scripts/story/gear_rules.gd" id="3_rules"]\n'
        + ext + "\n" + "\n".join(blocks)
        + '\n[resource]\nscript = ExtResource("3_rules")\n' + RULES
        + f'bases = Array[ExtResource("1_base")]([{refs(bases)}])\n'
        f'affixes = Array[ExtResource("2_affix")]([{refs(affixes)}])\n',
        encoding="utf-8", newline="\n",
    )
    print(f"{len(bases)} 種底材，{len(affixes)} 種詞綴")


if __name__ == "__main__":
    main()
