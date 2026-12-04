# 生成筛选栏按钮的四张九宫格贴图（32×32 TGA），边线烤在贴图里。
#
# 用法：python make-bar-skin.py
# 产出：插件\jcLFG\Media\bar-normal.tga / bar-hover.tga / bar-on.tga / bar-down.tga
# 另出 归档\功能截图-过程\_按钮皮预览.png（8 倍放大，只为肉眼检查，不进包）
#
# 几何：32×32、圆角 3px、1px 边线，四角各 4px 不拉伸（Bar.lua 的 EDGE = 4 要对上）。
# 改色只改下面的大写字表，重新跑一遍即可。

import math
import os
import struct

S = 48          # 贴图边长；目标显示高度 18px，缩放比 2.67，1px 边线才不会虚
R = 8.0         # 圆角半径（源图像素；缩到 18px 约 3px）
BORDER = 2.5    # 边线宽（源图像素；缩到 18px 约 0.94px，实心）

NORMAL = ((0x2C, 0x1B, 0x0D), (0x7A, 0x64, 0x40))
HOVER = ((0x3B, 0x25, 0x13), (0x8A, 0x6A, 0x44))
ON = ((0x8A, 0x66, 0x30), (0xF0, 0xD0, 0x8C))
DOWN = ((0x18, 0x0E, 0x05), (0x8C, 0x6B, 0x3E))

STATES = (("bar-normal", NORMAL), ("bar-hover", HOVER), ("bar-on", ON), ("bar-down", DOWN))

HERE = os.path.dirname(os.path.abspath(__file__))
PROJECT = os.path.dirname(os.path.dirname(HERE))
MEDIA = os.path.join(PROJECT, "插件", "jcLFG", "Media")


def coverage(px, py, half, radius):
    """圆角矩形的像素覆盖率，0..1；px/py 是像素中心到贴图中心的距离。"""
    dx = max(abs(px) - (half - radius), 0.0)
    dy = max(abs(py) - (half - radius), 0.0)
    d = math.hypot(dx, dy) - radius
    return max(0.0, min(1.0, 0.5 - d))


def pixels(fill, border):
    """返回自上而下的 RGBA 行，每行 S 个 (r,g,b,a)。"""
    rows = []
    for y in range(S):
        row = []
        for x in range(S):
            cx = x + 0.5 - S / 2.0
            cy = y + 0.5 - S / 2.0
            outer = coverage(cx, cy, S / 2.0, R)
            inner = coverage(cx, cy, S / 2.0 - BORDER, R - BORDER)
            if outer <= 0.0:
                row.append((0, 0, 0, 0))
                continue
            bc = max(0.0, outer - inner)
            fc = inner
            rgb = [(fill[i] * fc + border[i] * bc) / outer for i in range(3)]
            row.append((*(int(round(min(255.0, max(0.0, v)))) for v in rgb), int(round(outer * 255))))
        rows.append(row)
    return rows


def write_tga(path, rows):
    """32 位未压缩 TGA，原点左下（每行从下往上写），像素顺序 B G R A。"""
    header = bytes([0, 0, 2, 0, 0, 0, 0, 0, 0, 0, 0, 0]) + struct.pack("<HHBB", S, S, 32, 0x08)
    body = bytearray()
    for row in reversed(rows):
        for (r, g, b, a) in row:
            body += bytes((b, g, r, a))
    with open(path, "wb") as fh:
        fh.write(header)
        fh.write(body)


def main():
    os.makedirs(MEDIA, exist_ok=True)
    made = []
    for name, (fill, border) in STATES:
        path = os.path.join(MEDIA, name + ".tga")
        write_tga(path, pixels(fill, border))
        made.append(path)

    # 预览：四种状态各画一排「坦 / 疗 / 攻 / 过滤 / 屏蔽名单」同宽的按钮，8 倍放大
    try:
        from PIL import Image, ImageDraw
    except ImportError:
        print("没有 Pillow，跳过预览图")
    else:
        scale = 8
        widths = [17, 17, 17, 46, 100]
        gap = 3 * scale
        pad = 8 * scale
        row_h = 18 * scale
        w = pad * 2 + sum(x * scale for x in widths) + gap * (len(widths) - 1)
        h = pad * 2 + row_h * len(STATES) + 6 * scale * (len(STATES) - 1)
        img = Image.new("RGBA", (w, h), (0x12, 0x0D, 0x07, 255))
        draw = ImageDraw.Draw(img)
        for i, (name, _) in enumerate(STATES):
            src = Image.open(os.path.join(MEDIA, name + ".tga")).convert("RGBA")
            top = pad + i * (row_h + 6 * scale)
            x = pad
            for bw in widths:
                bw_px = bw * scale
                # 九宫格拉伸：四角 4px 不拉伸，中间平铺
                c = 10
                left = src.crop((0, 0, c, S)).resize((c * scale, row_h), Image.NEAREST)
                mid = src.crop((c, 0, S - c, S)).resize((max(1, bw_px - 2 * c * scale), row_h), Image.NEAREST)
                right = src.crop((S - c, 0, S, S)).resize((c * scale, row_h), Image.NEAREST)
                img.paste(left, (x, top), left)
                img.paste(mid, (x + c * scale, top), mid)
                img.paste(right, (x + bw_px - c * scale, top), right)
                x += bw_px + gap
        out = os.path.join(PROJECT, "归档/功能截图-过程", "_按钮皮预览.png")
        img.save(out)
        made.append(out)

    for path in made:
        print(path)


if __name__ == "__main__":
    main()
