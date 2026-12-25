"""Draws the toolbar icon, the K gear: a gear with a K cut out of it. White mask (L mode), 48x48 @2x TGA, as in
Seb's other mods. Dev only (needs Pillow and the Lato font in ~/Development/kesso247-brand); the TGA ships, this
script does not. Usage: python3 tools/art/make_icon.py <out.tga>"""
import math
import os
import sys
from PIL import Image, ImageDraw, ImageFont

U = 16  # draw at 16x, then shrink for smooth edges
FONT = os.path.expanduser("~/Development/kesso247-brand/fonts/Lato-Bold.ttf")
im = Image.new("L", (48 * U, 48 * U), 0)
d = ImageDraw.Draw(im)
C, BODY, TIP, TEETH = 24, 17.5, 22, 8

d.ellipse([(C - BODY) * U, (C - BODY) * U, (C + BODY) * U, (C + BODY) * U], fill=255)
for i in range(TEETH):
    a = 2 * math.pi * i / TEETH

    def at(r, w):
        return ((C + r * math.cos(a) - w * math.sin(a)) * U, (C + r * math.sin(a) + w * math.cos(a)) * U)

    d.polygon([at(BODY - 3, -4.6), at(TIP, -3.2), at(TIP, 3.2), at(BODY - 3, 4.6)], fill=255)
font = ImageFont.truetype(FONT, 25 * U)
b = d.textbbox((0, 0), "K", font=font)
d.text((24.4 * U - (b[0] + b[2]) / 2, 24 * U - (b[1] + b[3]) / 2), "K", font=font, fill=0,
       stroke_width=U // 2, stroke_fill=0)
im.resize((48, 48), Image.LANCZOS).save(sys.argv[1])
