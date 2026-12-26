"""「號碼開獎」的號碼球：白球上一條紅帶，滾 12 格，最後一格是開獎的金球。執行：python ball.py，存成 art/fx/ball.png。"""
import math

import numpy as np
from PIL import Image

import models
import native
import shop

CELL, FRAMES = 26, 12


def ball(turn, is_gold):
    m = models.Model(1)
    skin = dict(mat='PAINT', rough=.16, metal=.55 if is_gold else .05)
    m.ball((0, 0, 0), 9.0, 'f2b63c' if is_gold else 'f6efdc', **skin)
    if not is_gold:
        # 紅帶是一圈貼在球面上的小球，隨著 turn 往前滾。
        c, s = math.cos(turn), math.sin(turn)
        for step in range(64):
            for side in (-1.1, 0, 1.1):
                a = step * math.tau / 64; r = math.sqrt(9.0 ** 2 - (side + 4.2) ** 2)
                x, y, z = side + 4.2, math.cos(a) * r, math.sin(a) * r
                m.ball((x * c - z * s, y, x * s + z * c), .7, 'b8242c', **skin)
    return m


if __name__ == '__main__':
    shop.W, shop.H, shop.OX, shop.OY = CELL, CELL, 13, 13
    shop.AMB['night'] = (.34, .32, .40)
    lit = np.array([shop.L((10, 34, 46), (1, .92, .78), 120, 2.0), shop.L((-40, 10, -10), (.5, .55, 1), 120, 1.2)], shop.LT)
    shop.lamps = lambda mode: lit
    sheet = Image.new('RGBA', (CELL * (FRAMES + 1), CELL))
    for index in range(FRAMES + 1):
        rgb, g, _ = shop.shoot(ball(index * math.tau / FRAMES, index == FRAMES), 'night')
        cell = np.dstack([rgb.clip(0, 1) * 255, (g[..., 3] > .5) * 255]).astype('uint8')
        sheet.paste(Image.fromarray(cell), (index * CELL, 0))
    sheet.save(native.ART / 'fx' / 'ball.png')
