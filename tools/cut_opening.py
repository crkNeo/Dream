"""把開頭的十張圖拆層、補背景，給 scripts/story/prologue.gd 用。

python tools/cut_opening.py
原圖在 art/story/source/open_*，成品在 art/story/open/。座標都是原圖的像素（1344 x 756）。
"""
import os

import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

SRC = "art/story/source/open_"
OUT = "art/story/open/"
SIZE = (1344, 756)


def load(name):
    return np.array(Image.open(SRC + name).convert("RGB"))


def area(*shapes, soft=0.0):
    """多邊形遮罩，0 到 1。"""
    mask = Image.new("L", SIZE, 0)
    draw = ImageDraw.Draw(mask)
    for shape in shapes:
        draw.polygon([tuple(p) for p in shape], fill=255)
    if soft:
        mask = mask.filter(ImageFilter.GaussianBlur(soft))
    return np.array(mask).astype(np.float32) / 255.0


def grow(mask, by):
    kernel = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (abs(by) * 2 + 1,) * 2)
    hard = (mask > 0.5).astype(np.uint8)
    return (cv2.dilate if by > 0 else cv2.erode)(hard, kernel).astype(np.float32)


def soften(mask, by=0.8):
    return cv2.GaussianBlur(mask.astype(np.float32), (0, 0), by)


def mix(a, b, mask):
    mask = mask[..., None]
    return (a * (1 - mask) + b * mask).clip(0, 255).astype(np.uint8)


def patch(image, mask, reach=5):
    return cv2.inpaint(image, (mask > 0.02).astype(np.uint8), reach, cv2.INPAINT_TELEA)


def save(name, image, alpha=None):
    if alpha is None:
        Image.fromarray(image).save(OUT + name + ".jpg", quality=95, subsampling=0)
    else:
        layer = np.dstack([image, (alpha * 255).clip(0, 255).astype(np.uint8)])
        layer[layer[..., 3] == 0] = 0
        Image.fromarray(layer).save(OUT + name + ".png", optimize=True)


def light_only(lit, dark):
    """亮的減掉暗的，剩下的是光，用加的疊回去。"""
    return (lit.astype(np.int16) - dark).clip(0, 255).astype(np.uint8)


def tan(image, shape):
    """膚色調到和立繪一致，跟病床那張同一個方法。"""
    hue = cv2.cvtColor(image, cv2.COLOR_RGB2HSV)
    r, g, b = (image[..., i].astype(int) for i in range(3))
    skin = (area(shape) > 0) & (r > 95) & (r - b > 28) & (r > g + 12)
    skin &= ((hue[..., 0] < 17) | (hue[..., 0] > 174)) & (hue[..., 1] < 175)
    skin = cv2.morphologyEx(skin.astype(np.uint8), cv2.MORPH_CLOSE, np.ones((3, 3), np.uint8))
    print("  膚色", np.median(image[skin > 0], 0))
    return mix(image, image * np.array([0.92, 0.85, 0.76]), soften(skin))


# --- 病床、打電話：窗戶挖空，雨在後面畫 -----------------------------------

PANES = [
    [(285, 0), (427, 0), (427, 393), (292, 397)], [(473, 0), (664, 0), (664, 381), (473, 386)],
]


def wipe(image):
    """紙和筆換成桌面：旁邊桌面的顏色用二次曲面接過去。"""
    desk = area([(1062, 478), (1200, 462), (1256, 480), (1256, 532), (1330, 545), (1140, 622),
                 (1000, 556), (1042, 541), (1054, 521), (1057, 505)])
    yy, xx = np.mgrid[0:756, 0:1344]
    x, y = (xx - 1160) / 160.0, (yy - 540) / 80.0
    terms = np.stack([np.ones_like(x), x, y, x * x, x * y, y * y], -1)
    red, blue = image[..., 0].astype(int), image[..., 2].astype(int)
    # 紙很亮、筆偏冷，剩下的是木頭。
    wood = (red < 185) & (red - blue > 28) & (red > 85) & (desk > 0.5)
    things = grow(((red >= 185) | (red - blue <= 28) | (red <= 85)) & (desk > 0.5), 5) * desk
    clean = wood & (things < 0.5)
    level = [np.linalg.lstsq(terms[clean], image[..., i][clean].astype(float), rcond=None)[0]
             for i in range(3)]
    return mix(image, np.stack([terms @ each for each in level], -1), soften(things, 1.2))


def rooms():
    bed = load("12_give.jpg")
    hole = area(*PANES)
    # 雨是細細的亮線，先壓掉亮的，再抹平。
    flat = cv2.morphologyEx(bed, cv2.MORPH_OPEN, np.ones((9, 9), np.uint8))
    save("pane", mix(bed, cv2.GaussianBlur(flat, (0, 0), 5), hole))
    # 椅背上那件大衣擋在窗戶前面，兩張圖的位置一樣。
    coat = area([(500, 400), (510, 366), (560, 344), (578, 318), (600, 301), (666, 296), (666, 400)])
    bed = tan(bed, [(690, 130), (860, 130), (870, 250), (860, 340), (780, 330), (700, 260)])
    bed = tan(bed, [(548, 588), (560, 560), (620, 558), (640, 580), (752, 572), (752, 660), (640, 658),
                    (604, 640), (600, 600)])
    save("bed", bed, 1 - soften(hole * (1 - coat), 0.6))
    phone = load("11_bedside.jpg")
    phone = tan(phone, [(795, 130), (960, 120), (1000, 230), (1000, 370), (940, 360), (800, 330)])
    # 桌上的紙筆抹掉，才不會像要拿來寫。
    phone = wipe(phone)
    save("phone", phone, 1 - soften(hole * (1 - coat), 0.6))


# --- 走廊：櫃台抹掉，紅燈另外一層 -----------------------------------------


def hall():
    lit = load("3_hall.jpg")
    # 左下角的櫃台會跟鏡頭打架，抹掉。
    dark = patch(lit, grow(area([(0, 632), (628, 632), (628, 756), (0, 756)]), 1), 9)
    # 沒亮的燈：把那一點和紅暈拿掉。
    grey = dark.max(2, keepdims=True) * 0.0 + dark.min(2, keepdims=True) * np.array([1.02, 0.9, 1.12])
    yy, xx = np.mgrid[0:756, 0:1344]
    far = np.hypot(xx - 672, (yy - 360) * 0.8)
    red = (dark[..., 0].astype(int) - dark[..., 2] > 5).astype(np.float32)
    off = mix(dark, grey, soften(grow(red, 5) * (far < 260), 3))
    off = patch(off, area([(664, 315), (680, 315), (680, 331), (664, 331)]), 5)
    save("hall", off)
    # 紅光沿著走廊的線條亮起來，離燈越遠越弱。
    line = dark.max(2).astype(np.float32) / 255.0
    fall = np.exp(-np.hypot(xx - 672, (yy - 323) * 1.1) / 235.0)
    wash = (0.05 + line * 1.5) * fall * 255.0
    core = np.exp(-(np.hypot(xx - 672, yy - 323) / 5.0) ** 2) * 255
    halo = np.exp(-np.hypot(xx - 672, yy - 323) / 26.0) * 120
    pool = np.exp(-(((xx - 672) / 26.0) ** 2 + ((yy - 520) / 70.0) ** 2)) * 60
    glow = np.dstack([wash + core + halo + pool, core * 0.42 + halo * 0.12, core * 0.36 + halo * 0.14])
    save("hall_red", glow.clip(0, 255).astype(np.uint8))


# --- 門 -------------------------------------------------------------------


def doors():
    shut = np.array(Image.open(SRC + "4a_fixed.png").convert("RGB"))
    clean = shut.astype(np.float32)
    # 腳影由程式畫，會動。這裡把它們抹掉，兩邊的光接起來。
    for y in range(599, 756):
        part = (y - 599) / 157.0
        left, right = int(628 - 60 * part), int(718 + 56 * part)
        a, b = clean[y, left - 6:left - 1].mean(0), clean[y, right + 2:right + 7].mean(0)
        t = np.linspace(0, 1, right - left)[:, None]
        clean[y, left:right] = a * (1 - t) + b * t
    save("door_shut", clean.clip(0, 255).astype(np.uint8))
    wide = load("4b_door.jpg")
    leaf = [(552, 133), (669, 168), (669, 569), (552, 602)]
    save("door_leaf", wide, area(leaf))
    # 門後面全黑，門轉開之前都被門擋著，看不到。
    wide = mix(wide, np.zeros_like(wide), area(leaf, soft=0.6))
    # 那隻手不要了，人在下一個鏡頭才整個出現。這裡只看到光。
    dark = area([(667, 140), (792, 140), (792, 510), (667, 510)], soft=3) * area(
        [(667, 136), (793, 136), (793, 520), (667, 520)])
    save("door_open", even_floor(mix(wide, np.full_like(wide, 6), dark)))


# --- 大衣站起來 -----------------------------------------------------------

COAT = [
    (755, 63), (775, 50), (820, 49), (850, 62), (870, 84), (925, 99), (952, 124), (987, 164),
    (1030, 203), (1042, 220), (1057, 246), (1087, 264), (1100, 290), (1091, 322), (1060, 342),
    (1033, 339), (1013, 312), (1000, 290), (960, 258), (920, 227), (919, 346), (932, 350), (930, 382),
    (937, 430), (949, 500), (956, 600), (870, 604), (845, 606), (834, 553), (803, 550), (795, 488),
    (783, 550), (739, 550), (735, 602), (725, 604), (661, 561), (667, 500), (680, 442), (677, 430),
    (684, 351), (696, 345), (699, 235), (640, 264), (582, 312), (562, 332), (540, 334), (514, 313),
    (501, 285), (504, 269), (535, 244), (580, 214), (620, 189), (654, 149), (687, 107), (735, 89),
]


def rise():
    """大衣站起來的背影：只借 6b 那件的輪廓，正面的翻領和扣子都不要，光從牠前面透過來。"""
    before, after = load("6a_chair_v2.jpg"), load("6b_rise.jpg")
    moved = np.abs(after.astype(int) - before).max(2)
    seen = cv2.morphologyEx((moved > 7).astype(np.uint8), cv2.MORPH_CLOSE, np.ones((7, 7), np.uint8))
    rough = area(COAT)
    coat = np.maximum(grow(rough, -5), grow(rough, 4) * seen)
    coat = np.maximum(coat, area([(850, 520), (944, 520), (957, 597), (906, 607), (846, 608)]))
    # 腋下和下襬的小洞補起來。
    coat = grow(grow(coat, 9), -9)
    # 會放大兩倍，邊緣先磨平，不然看得到鋸齒。
    coat = np.clip((cv2.GaussianBlur(coat, (0, 0), 3.0) - 0.5) * 3.0 + 0.4, 0, 1)
    # 袖子和兩側的皺褶用原圖的，中間的翻領、扣子、口袋換成一整片背布。
    cloth = after.astype(np.float32)
    panel = area([(752, 74), (770, 58), (822, 54), (862, 88), (912, 130), (921, 250), (934, 420),
                  (964, 640), (690, 640), (708, 420), (704, 250), (700, 128), (728, 100)])
    yy, xx = np.mgrid[0:756, 0:1344]
    fold = 1 + 0.10 * np.sin((xx - 806) / 17.0 + yy / 210.0) * np.clip((yy - 190) / 200.0, 0, 1)
    fold -= 0.22 * np.clip(np.abs(xx - 806) / 130.0, 0, 1) ** 2
    plain = np.array([38, 37, 45], np.float32) * fold[..., None]
    back = mix(cloth, plain, soften(panel, 5))
    pen = ImageDraw.Draw(image := Image.fromarray(back))
    ink = (9, 7, 13)
    # 領子、肩膀的接縫、背後正中的線和下面的開衩。
    pen.line([(748, 100), (776, 113), (806, 117), (838, 113), (870, 98)], fill=ink, width=4, joint="curve")
    pen.line([(716, 178), (760, 192), (806, 196), (856, 191), (912, 174)], fill=ink, width=3, joint="curve")
    pen.line([(806, 119), (804, 260), (807, 430)], fill=ink, width=3, joint="curve")
    pen.polygon([(807, 430), (799, 640), (821, 640)], fill=ink)
    for x, top, lean in ((760, 300, -10), (846, 280, 12), (735, 420, -8), (880, 400, 14)):
        pen.line([(x, top), (x + lean, top + 130)], fill=(20, 18, 26), width=4)
    back = np.array(image)
    # 光在牠前面：整件壓暗，只有靠近燈的邊緣亮一條細線。
    deep = cv2.distanceTransform((coat > 0.5).astype(np.uint8), cv2.DIST_L2, 5)
    near = np.exp(-np.hypot(xx - 806, yy - 300) / 190.0)
    rim = np.clip(1.3 - deep / 2.2, 0, 1) * (deep > 0) * np.clip(near * 1.7, 0, 1)
    lit = np.full(after.shape, (232, 150, 70), np.uint8)
    save("coat_back", mix((back * 0.62).astype(np.uint8), lit, soften(rim, 0.7)), coat)


def pocket_off(image, phone, reach):
    """口袋裡的手機關掉：手機那塊填成布，再把光暈除掉，線條留著。光另外存。"""
    at = np.mean(phone, 0)
    yy, xx = np.mgrid[0:756, 0:1344]
    far = np.hypot(xx - at[0], yy - at[1])
    slab = grow(area(phone), 3)
    around = image[(far < 30) & (slab < 0.5) & (image.max(2) > 60)]
    flat = mix(image, np.full_like(image, np.median(around, 0).astype(np.uint8)), soften(slab, 0.7))
    level = cv2.medianBlur(flat.max(2), 31).astype(np.float32)
    level = np.maximum(cv2.GaussianBlur(level, (0, 0), 5), 1)
    ratio = np.minimum(1.0, 47.0 / level)[..., None]
    calm = flat.astype(np.float32) * ratio
    calm = calm.max(2, keepdims=True) * np.array([0.9, 0.9, 1.0]) * 0.7 + calm * 0.3
    edge = np.clip((reach - far) / (reach * 0.35), 0, 1)
    dark = mix(image, calm, edge)
    # 口袋口那條線被手機蓋住了，補回來。
    pen = Image.fromarray(dark)
    ImageDraw.Draw(pen).line([(phone[0][0] - 6, phone[0][1] + 2), (phone[3][0] + 7, phone[3][1] - 1)],
                             fill=(8, 8, 12), width=2)
    dark = np.array(pen)
    return dark, (light_only(image, dark) * np.clip(1.2 - far / reach, 0, 1)[..., None]).astype(np.uint8)


def tan_coat(image):
    """提燈的人改穿土黃色大衣，才不會和病人那件深色的搞混。黑線和藍色的邊光不動。"""
    left = [(584, 212), (635, 179), (663, 207), (663, 300), (660, 414), (652, 530), (611, 530), (606, 440),
            (600, 420), (562, 428), (557, 345), (567, 267)]
    right = [(690, 184), (733, 224), (753, 326), (762, 421), (738, 424), (742, 515), (712, 525), (709, 414),
             (704, 300), (702, 240), (676, 214)]
    level = image.astype(np.float32).mean(2, keepdims=True)
    cloth = np.array([164, 122, 72], np.float32) * np.clip(level / 88.0, 0.17, 1.35)
    sheen = (image[..., 2].astype(int) > image[..., 0].astype(int) + 14).astype(np.float32)
    where = soften(area(left, right) * (1 - soften(sheen, 1.0)), 1.0)
    return mix(image, cloth, where)


def even_floor(image):
    """門口地上的光，左右兩半亮度不同，中間有一條直的接縫。抹勻成一片。"""
    floor = area([(552, 602), (669, 571), (669, 556), (793, 560), (793, 608), (875, 756), (469, 756)])
    lit = floor * (image[..., 0] > 120)
    top = cv2.GaussianBlur(image.astype(np.float32) * lit[..., None], (0, 0), 38)
    even = top / np.maximum(cv2.GaussianBlur(lit, (0, 0), 38), 0.01)[..., None]
    return mix(image, even, soften(lit, 0.8))


def front():
    image = load("14_behind.jpg")
    dark, glow = pocket_off(image, [(744, 241), (748, 229), (778, 226), (780, 238)], 110)
    save("coat", dark)
    save("coat_glow", glow)
    # 她另外一層：大衣變成遊戲裡的紫，她的顏色不變。
    ines = area([(452, 380), (478, 345), (498, 316), (532, 310), (552, 326), (552, 404), (536, 420),
                 (536, 446), (562, 456), (562, 494), (524, 524), (508, 640), (552, 690), (552, 730),
                 (520, 754), (384, 754), (384, 700), (366, 660), (384, 560), (420, 440), (474, 412)])
    save("coat_ines", dark, soften(ines, 3))
    save("man", tan_coat(load("13_man.jpg")))
    save("eyes", load("7_eyes.jpg"))


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for step in (rooms, hall, doors, rise, front):
        print(step.__name__)
        step()
