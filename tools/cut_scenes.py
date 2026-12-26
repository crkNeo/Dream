"""把六張過場大圖拆層、補背景，給 scripts/story/story_shot.gd 用。

python tools/cut_scenes.py
原圖在 art/story/source/scene_*，成品在 art/story/open/。座標都是原圖的像素（1344 x 756）。
"""
import math

import cv2
import numpy as np

import cut_opening as cut
from cut_opening import area, light_only, mix, patch, save, soften

cut.SRC = "art/story/source/scene_"


def disc(at, reach):
    return [(at[0] + reach * math.cos(i / 40 * math.tau), at[1] + reach * math.sin(i / 40 * math.tau))
            for i in range(40)]


# --- 車上：玻璃外面、兩支雨刷、車內 ---------------------------------------

GLASS = [
    (238, 84), (330, 80), (820, 71), (850, 82), (1062, 82), (1088, 74), (1344, 80), (1344, 478),
    (1130, 466), (850, 455), (718, 452), (690, 450), (650, 438), (585, 432), (520, 441),
    (478, 457), (452, 480), (332, 482), (312, 445), (212, 128), (218, 100),
]
MIRROR = [
    (925, 78), (960, 78), (958, 122), (1066, 122), (1080, 138), (1076, 196), (1064, 208),
    (955, 214), (952, 226), (926, 226), (924, 214), (814, 208), (798, 192), (802, 136), (816, 124),
    (930, 122),
]
WIPERS = [
    [(476, 462), (478, 449), (560, 401), (690, 350), (830, 312), (915, 299), (919, 315),
     (830, 346), (700, 388), (585, 430), (566, 430), (560, 424), (505, 460)],
    [(858, 466), (878, 447), (960, 402), (1080, 349), (1200, 313), (1285, 298), (1291, 313),
     (1190, 350), (1080, 391), (1000, 432), (980, 433), (975, 425), (905, 466)],
]


def car():
    image = cut.load("car.jpg")
    # 儀表板的數字：蓋掉那一圈，刻度留著。
    dial = area(disc((507, 585), 43)) * (1 - area(disc((507, 585), 27)))
    ink = image[..., 2] > 34
    needle = area([(468, 605), (468, 595), (512, 580), (514, 590)])
    ends = area(disc((476, 604), 6), disc((539, 604), 6))
    image = patch(image, np.maximum(dial * ink * (1 - needle), ends), 3)
    cabin = 1 - area(GLASS) * (1 - area(MIRROR))
    save("car_in", image, soften(cabin))
    outside = patch(image, area(*WIPERS), 6)
    save("car_out", outside)
    for index, shape in enumerate(WIPERS):
        save(f"wiper_{index}", image, soften(area(shape) * (1 - cabin)))


# --- 公車：後窗外面、車廂 -------------------------------------------------

REAR = [
    (382, 197), (660, 192), (960, 194), (990, 200), (1002, 222), (1010, 424), (988, 424),
    (978, 440), (978, 470), (948, 470), (944, 440), (932, 426), (826, 427), (812, 440), (806, 499),
    (408, 498), (376, 432), (366, 416), (357, 410), (363, 216), (368, 204),
]
BARS = [
    [(877, 185), (896, 185), (896, 495), (877, 495)], [(869, 338), (890, 338), (890, 390), (869, 390)],
    [(958, 185), (980, 185), (980, 500), (958, 500)],
    [(400, 185), (416, 185), (424, 212), (416, 228), (400, 228), (391, 212)],
    [(918, 185), (936, 185), (944, 214), (936, 232), (918, 232), (910, 214)],
]


def bus():
    image = cut.load("bus.jpg")
    room = 1 - area(REAR) * (1 - area(*BARS))
    save("bus_in", image, soften(room))
    save("bus_out", patch(image, area(*BARS), 6))


# --- 床頭：手機不亮的那一張，和手機的光 -----------------------------------

TABLE = [(0, 545), (170, 508), (640, 545), (640, 600), (560, 640), (0, 756)]
PHONE = [(186, 628), (366, 552), (386, 550), (474, 565), (478, 584), (318, 664), (296, 664), (188, 648)]
GLASS_CUP = [(182, 432), (292, 432), (280, 566), (262, 576), (208, 574), (194, 562)]


def phone():
    image = cut.load("phone.jpg")
    shine = np.clip((image[..., 2].astype(np.float32) - 52) / 60, 0, 1)
    where = area(TABLE) * (1 - area(PHONE)) * (1 - area(GLASS_CUP))
    wood = np.zeros_like(image) + np.array([76, 46, 33], np.uint8)
    dark = mix(image, wood, soften(shine * where, 1.2))
    dark = mix(dark, (dark * 0.45).astype(np.uint8), area(PHONE, soft=1.0) * 0.8)
    save("phone_off", dark)
    save("phone_glow", light_only(image, dark))


# --- 簽名：第五格先空著，叉由程式畫 ---------------------------------------


def sign():
    image = cut.load("sign.jpg")
    tick = area([(512, 540), (548, 530), (560, 545), (558, 576), (520, 580), (512, 566)])
    paper = np.zeros_like(image) + np.median(image[600:640, 480:520].reshape(-1, 3), 0).astype(np.uint8)
    save("sign", mix(image, paper, soften(tick)))


if __name__ == "__main__":
    car()
    bus()
    phone()
    sign()
    for name in ("crouch", "wake"):
        save(name, cut.load(name + ".jpg"))
