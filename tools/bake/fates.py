"""三種去留的小場景：清除是倒空的罐子，收押是架上亮著的罐子，歸還是打開的門。
和鋪子同一套烤圖，像素大小、木頭和燈光都一樣。執行：python fates.py，存成 art/ui/fates.png（由上往下三格）。"""
import math
import random

import numpy as np
from PIL import Image

import native
import shop
from rt import Model

W, H = 162, 54
WOOD, WOOD2, DARK, BRASS, PAPER = shop.WOOD, shop.WOOD2, shop.DARK, shop.BRASS, shop.PAPER
CORK, GLASS = 'b08a58', '3c4a66'
L = shop.L


def jar(m, x, y, z, light=None, grow=1.0):
    """直立的罐子。有光的整個玻璃亮起來。"""
    r = 6.2 * grow
    if light:
        m.cyl((x, y, z), (x, y, z + 13 * grow), r, r, light, 'GLOW', emis=.75)
        m.ball((x + 1.5, y + 1.5, z + 6 * grow), r * .72, 'ffd8c8', 'GLOW', emis=1)
    else:
        m.cyl((x, y, z), (x, y, z + 13 * grow), r, r, GLASS, rough=.12)
    m.cyl((x, y, z + 13 * grow), (x, y, z + 16 * grow), r, r * .66, light or GLASS, rough=.12)
    m.cyl((x, y, z + 15.6 * grow), (x, y, z + 17 * grow), r * .8, r * .8, BRASS, rough=.3)
    m.cyl((x, y, z + 16.5 * grow), (x, y, z + 21 * grow), r * .62, r * .7, CORK, rough=.95)


def tag(m, x, y, z):
    m.box(x, x + .6, y - 4, y + 4, z - 9, z, PAPER, rough=.95)
    for k in range(3):
        m.box(x + .6, x + .8, y - 2.6, y + 2.4 - k, z - 3 - k * 2, z - 2.3 - k * 2, '8a7a66')
    m.cyl((x, y, z), (x - 1, y, z + 5), .4, .4, 'a83a3a')


def cleared():
    """罐子倒在櫃台上，裡面什麼都沒有，只剩一點粉末。"""
    m, r = Model(7), random.Random(3)
    m.box(-90, 110, -34, 90, -8, 0, '8a5a38', 'PLANK', ra=13, rough=.5)
    m.box(-90, 110, 90, 92, -7, -1, BRASS, rough=.35)
    m.box(-90, 110, -40, -34, -8, 60, shop.PLASTER); m.box(-90, 110, -34, -33, 0, 9, WOOD2, 'PLANK', ra=9)
    a, b = np.array((-13, 5, 7.6)), np.array((9, 5, 7.6))
    m.cyl(a, b, 7.5, 7.5, '4f6284', rough=.1); m.cyl(b, b + (4, 0, 0), 7.5, 5, '4f6284', rough=.1)
    m.cyl(b + (3.6, 0, 0), b + (5.4, 0, 0), 5.8, 5.8, BRASS, rough=.3); m.cyl(b + (5.3, 0, 0), b + (5.7, 0, 0), 4.2, 4.2, '141020')
    m.box(-11, 7, 9.6, 10.2, 12, 13, 'cfe0ff', emis=.4); m.box(-11, -3, 11.4, 11.8, 9.6, 10.2, '9db8e8', emis=.3) # 玻璃上的反光
    m.cyl((30, 14, 3.4), (36, 18, 3.4), 3.4, 3.9, CORK, rough=.95)
    for _ in range(46):
        far = r.random() ** .6 * 26; m.ball((17 + far, 5 + r.gauss(0, 1.5 + far * .22), .3), r.uniform(.4, 1.1), 'dfe9ff', emis=.3)
    m.box(-52, -26, -16, 2, 0, 3, '5b2a30'); m.box(-51, -27, -15, 1, 3, 4.4, PAPER)
    m.cyl((56, -14, 0), (56, -14, 2), 6, 6, '2a2430'); m.cyl((56, -14, 2), (56, -14, 12), 1.8, 3.6, WOOD)
    lamps = [L((10, 30, 60), (.62, .76, 1.0), 150, 3.4), L((-60, 20, 40), (.45, .55, 1.0), 120, 1.6), L((70, 20, 30), (1, .66, .36), 90, .8)]
    return m, lamps, (82, 24)


def kept():
    """架子上的一格，別的罐子是暗的，只有這一罐亮著。"""
    m = Model(8)
    m.box(-2, 0, -90, 90, -70, 60, DARK)
    for z in (-64, -30, 0, 34):
        m.box(0, 22, -90, 90, z - 3, z, WOOD); m.box(22, 22.8, -90, 90, z - 2.6, z - .6, WOOD2)
    for y in (-54, -18, 18, 54):
        m.box(0, 21, y - 1.5, y + 1.5, -70, 60, WOOD2); m.box(22.8, 23.6, y + 12, y + 24, -2.6, -.4, BRASS, rough=.3)
    jar(m, 11, 0, 0, 'd8344a', 1.12); tag(m, 19, 0, 11)
    for y, z in ((-36, 0), (36, 0), (-66, 0), (66, 0), (0, -30), (36, -30), (-36, -30)):
        jar(m, 10, y, z)
    lamps = [L((26, 4, 14), (1, .22, .26), 74, 3.2), L((60, -40, 60), (1, .64, .34), 170, 2.2), L((50, 60, 30), (.4, .4, .9), 120, .8)]
    return m, lamps, (74, 28)


def returned():
    """門開著，外面的光照進來，地上一條亮的路。"""
    m = Model(9)
    m.box(-90, 100, -8, 90, -8, 0, WOOD, 'PLANK', ra=11)
    for x0, x1 in ((-90, -15), (15, 100)):
        m.box(x0, x1, -6, 0, 0, 120, shop.PLASTER); m.box(x0, x1, 0, 1.6, 0, 20, WOOD2, 'PLANK', ra=8); m.box(x0, x1, 0, 2.4, 20, 22, WOOD)
    m.box(-15, 15, -6, 0, 46, 120, shop.PLASTER)
    for x in (-17, 15):
        m.box(x, x + 2.4, -6, 2.4, 0, 47, WOOD)
    m.box(-17, 17.4, -6, 2.4, 45, 48, WOOD)
    m.box(-15, 15, -8, -6, 0, 46, 'f6bf6c', 'GLOW', emis=.8)
    m.box(-18, -15, 3, 29, 1, 45, '7a3b2c', 'PAINT', rough=.5); m.box(-15, -14.4, 7, 25, 22, 40, '46618c', rough=.2); m.box(-15, -14.2, 15.4, 16.6, 22, 40, WOOD2); m.box(-15, -14.4, 7, 25, 5, 17, '8e4836'); m.ball((-14, 26.5, 21), 1.5, BRASS, rough=.3)
    m.box(-12, 12, 6, 24, 0, .8, '6b2638', rough=.98); m.box(-10, 10, 8, 22, .8, 1, '7f2f42', rough=.98)
    m.cyl((38, 12, 0), (38, 12, 14), 5, 5.6, '3a4a58', 'METAL', rough=.5)
    for a, b, tint in ((2, 1, '2a2430'), (-2, 1, '6b2638'), (0, -2, '2f5a4c')):
        m.cyl((38 + a, 12 + b, 4), (38 + a * 2, 12 + b * 2, 27), .9, .9, tint)
    lamps = [L((0, 5, 26), (1, .74, .38), 150, 4.2), L((0, 26, 12), (1, .7, .36), 80, 2.2), L((-60, 50, 60), (.4, .5, 1), 160, 1.3)]
    return m, lamps, (70, 45)


if __name__ == '__main__':
    shop.W, shop.H = W, H
    shop.AMB['night'] = (.13, .11, .19)
    rows = []
    for make in (cleared, kept, returned):
        model, lamps, (shop.OX, shop.OY) = make()
        shop.lamps = lambda mode, lit=lamps: np.array(lit, shop.LT)
        rgb, _, _ = shop.shoot(model, 'night')
        rows.append((rgb.clip(0, 1) * 255).astype('uint8'))
    Image.fromarray(np.vstack(rows)).save(native.ART / 'ui' / 'fates.png')
