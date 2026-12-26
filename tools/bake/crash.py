"""「路燈砸落」的路燈：用街上那盞的模型，烤成倒下來的一連串姿勢，最後一格是躺平又熄掉的。
執行：python crash.py，存成 art/fx/crash.png（6 欄 2 列，每格 200×150，支點在 (62, 122)）。"""
import math

import numpy as np
from PIL import Image

import models
import native
import shop

W, H, OX, OY, COLUMNS = 200, 150, 62, 122, 6
TURNS = [-.42, -.36, -.26, -.10, .12, .40, .72, 1.04, 1.30, 1.47, 1.53, 1.53]


def lean(turn):
    """在畫面的平面上轉：u 是畫面往右的方向。"""
    c, s, r = math.cos(turn), math.sin(turn), math.sqrt(.5)

    def move(p):
        across, deep = (p[0] - p[1]) * r, (p[0] + p[1]) * r
        side, up = across * c + p[2] * s, -across * s + p[2] * c
        return ((side + deep) * r, (deep - side) * r, up + 2.5)
    return move


def pose(turn, is_lit):
    plain = models.Model
    move = lean(turn)

    class Leaning(plain):
        def __init__(self, *args):
            super().__init__(*args); self.T = move
    models.Model = Leaning
    m = models.lamp()
    models.Model = plain
    head = move((12.5, -12.5, 67))
    if not is_lit:
        for part in m.L:
            if part['emis'] > .5:
                part['emis'] = 0; part['col'] = (.20, .18, .22)
    lamps = [shop.L((-40, 60, 120), (.45, .58, 1.0), 260, 3.6), shop.L((90, 40, 90), (.8, .7, .9), 220, 1.4)]
    if is_lit:
        lamps.append(shop.L(head, (1, .72, .36), 70, 3.0))
    return m, lamps


if __name__ == '__main__':
    shop.W, shop.H, shop.OX, shop.OY = W, H, OX, OY
    shop.AMB['night'] = (.16, .16, .26)
    sheet = Image.new('RGBA', (W * COLUMNS, H * 2))
    for index, turn in enumerate(TURNS):
        model, lamps = pose(turn, index < len(TURNS) - 1)
        shop.lamps = lambda mode, lit=lamps: np.array(lit, shop.LT)
        rgb, g, _ = shop.shoot(model, 'night')
        cell = np.dstack([rgb.clip(0, 1) * 255, (g[..., 3] > .5) * 255]).astype('uint8')
        sheet.paste(Image.fromarray(cell), (index % COLUMNS * W, index // COLUMNS * H))
    sheet.save(native.ART / 'fx' / 'crash.png')
