"""排出天賦樹，寫成 data/talents.tres。

用法：python tools/make_talents.py
結構照 PoE：中間出發，過路小點加一點點，走到中點或核心才有明顯的效果，相鄰方向有橋。
節點的名稱、數值、位置都在這裡改，不要直接改 .tres。
"""

import math
from pathlib import Path

OUT = Path(__file__).resolve().parent.parent / "data" / "talents.tres"
CAP, WASH = 40, 30
SMALL, NOTABLE, KEYSTONE = 0, 1, 2
# 對應 SkillData.Element。照順序繞一圈，相鄰的方向比較合得來。
ELEMENTS = [("fear", 0), ("repeat", 2), ("omen", 3), ("wake", 4), ("desire", 1)]
# 每個方向 11 個：入口、過路、左邊兩小點加中點、右邊兩小點加中點、過路、小點、核心。
NODES = {
    "fear": [
        {"fear": 0.08}, {"vision": 5},
        {"fear_damage": 0.1}, {"fear_damage": 0.1}, ("越想越怕", {"fear_damage": 0.25, "fear_time": 1}),
        {"fear": 0.04}, {"fear": 0.04}, ("嚇一跳", {"fear": 0.12, "damage": 0.1}),
        {"vision": 5}, {"fear_damage": 0.1}, ("惡性循環", {"vicious": 0.6}),
    ],
    "repeat": [
        {"speed": 0.03}, {"calm": 5},
        {"cooldown": 0.03}, {"cooldown": 0.03}, ("再來一次", {"cooldown": 0.08, "speed": 0.04}),
        {"repeat": 0.04}, {"repeat": 0.04}, ("越打越順", {"repeat": 0.12, "move": 0.05}),
        {"calm": 5}, {"speed": 0.03}, ("沒完沒了", {"endless": 0.2}),
    ],
    "omen": [
        {"crit_rate": 0.2}, {"calm": 5},
        {"crit_rate": 0.25}, {"crit_rate": 0.25}, ("早一步看到", {"crit_rate": 0.7, "ranged": 0.12}),
        {"crit_damage": 0.15}, {"crit_damage": 0.15}, ("正中要害", {"crit_damage": 0.4, "crit_rate": 0.2}),
        {"brave": 5}, {"crit_damage": 0.15}, ("早知如此", {"foretold": 1.0}),
    ],
    "wake": [
        {"sleep": 6}, {"brave": 5},
        {"sleep": 8}, {"sleep": 8}, ("睡得沉", {"sleep": 20, "tough": 0.03}),
        {"tough": 0.02}, {"tough": 0.02}, ("翻個身", {"tough": 0.06, "dodge": 0.1}),
        {"brave": 5}, {"damage": 0.08}, ("清醒夢", {"lucid": 0.5}),
    ],
    "desire": [
        {"desire": 20}, {"vision": 5},
        {"desire": 8}, {"desire": 8}, ("多看一眼", {"desire": 24, "spell": 0.12}),
        {"desire_time": 0.3}, {"desire_time": 0.3}, ("捨不得走", {"desire_time": 1, "tough": 0.04}),
        {"vision": 5}, {"spell": 0.08}, ("萬人迷", {"beloved": 1.0}),
    ],
}
# 每個方向和下一個方向中間的橋。
BRIDGES = [{"melee": 0.1}, {"ranged": 0.1}, {"melee": 0.1}, {"move": 0.04}, {"spell": 0.1}]
# 每個位置：偏幾度、離中間多遠、連到同方向的第幾個（-1 是中間）。
PLACES = [
    (0, 28, -1), (0, 54, 0),
    (-15, 78, 1), (-21, 101, 2), (-23, 127, 3),
    (15, 78, 1), (21, 101, 5), (23, 127, 6),
    (0, 86, 1), (0, 110, 8), (0, 137, 9),
]
WIDE = 1.3


def spot(degrees: float, far: float) -> str:
    angle = math.radians(degrees - 90)
    return f"Vector2({math.cos(angle) * far * WIDE:.1f}, {math.sin(angle) * far:.1f})"


def main() -> None:
    blocks, names = [], []

    def add(name: str, title: str, element: int, kind: int, stats: dict, at: str, links: list):
        names.append(name)
        listed = ", ".join(f'&"{key}": {float(value)}' for key, value in stats.items())
        linked = ", ".join(f'&"{link}"' for link in links)
        blocks.append(
            f'[sub_resource type="Resource" id="{name}"]\nscript = ExtResource("1_node")\n'
            f'id = &"{name}"\ntitle = "{title}"\nelement = {element}\nkind = {kind}\n'
            f"stats = Dictionary[StringName, float]({{{listed}}})\n"
            f"at = {at}\nlinks = Array[StringName]([{linked}])\n"
        )

    for turn, (way, element) in enumerate(ELEMENTS):
        for index, (node, (lean, far, back)) in enumerate(zip(NODES[way], PLACES)):
            title, stats = node if isinstance(node, tuple) else ("", node)
            kind = KEYSTONE if index == 10 else NOTABLE if title else SMALL
            link = "start" if back < 0 else f"{way}_{back}"
            add(f"{way}_{index}", title, element, kind, stats, spot(turn * 72 + lean, far), [link])
        after = ELEMENTS[(turn + 1) % 5][0]
        add(f"{way}_{after}", "", element, SMALL, BRIDGES[turn], spot(turn * 72 + 36, 50),
            [f"{way}_1", f"{after}_1"])
    listed = ", ".join(f'SubResource("{name}")' for name in names)
    OUT.write_text(
        f'[gd_resource type="Resource" script_class="TalentTree" load_steps={len(names) + 3} format=3]\n\n'
        '[ext_resource type="Script" path="res://scripts/story/talent_data.gd" id="1_node"]\n'
        '[ext_resource type="Script" path="res://scripts/story/talent_tree.gd" id="2_tree"]\n\n'
        + "\n".join(blocks)
        + f'\n[resource]\nscript = ExtResource("2_tree")\ncap = {CAP}\nwash_cost = {WASH}\n'
        f'nodes = Array[ExtResource("1_node")]([{listed}])\n',
        encoding="utf-8", newline="\n",
    )
    print(f"{len(names)} 個節點")


if __name__ == "__main__":
    main()
