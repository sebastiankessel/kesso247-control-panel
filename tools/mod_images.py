#!/usr/bin/env python3
"""Builds the mod.io images (1920 x 1080) in _metadata/ from two screenshots in assets/screenshots/:
window.png, the Control Panel's own page with all the mods in the list (3090 x 1708, Seb, 2026-12-28), and
platform-picker.png, the Platform Picker page (3272 x 1996, Seb, 2026-12-25). 0.png is the cover, 1.png the same as first
gallery image, 2.png and 3.png the feature cards. A new screenshot needs new crops. Dev only, not shipped. Needs Pillow and the
kesso247-brand folder (~/Development/kesso247-brand, or KESSO_BRAND).

Usage: python3 tools/mod_images.py"""
import os
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "src/kesso247_control_panel/_metadata"
BRAND = Path(os.environ.get("KESSO_BRAND", "~/Development/kesso247-brand")).expanduser()
sys.path.insert(0, str(BRAND / "title"))
import make_title as mt  # noqa: E402

H = 1080
SHOTS = {n: Image.open(ROOT / f"assets/screenshots/{n}.png").convert("RGB") for n in ("window", "platform-picker")}
CROP = {  # screenshot, then left, top, right, bottom in its pixels
    "window": ("window", (56, 62, 3004, 1674)),
    "top": ("window", (56, 62, 3004, 760)),  # without the empty part below the settings
    "list": ("window", (80, 180, 612, 730)),
    "clicks": ("platform-picker", (730, 526, 3010, 1108)),
    "choices": ("platform-picker", (730, 1130, 3010, 1642)),
}
BACKGROUND = mt.background()


def card(bg, name, x, y, w, radius=14):
    shot, box = CROP[name]
    im = SHOTS[shot].crop(box)
    im = im.resize((w, round(im.height * w / im.width)), Image.LANCZOS)
    shadow = Image.new("RGBA", (w + 60, im.height + 60), (0, 0, 0, 0))
    ImageDraw.Draw(shadow).rounded_rectangle((30, 36, w + 30, im.height + 36), radius, fill=(0, 0, 0, 110))
    shadow = shadow.filter(ImageFilter.GaussianBlur(14))
    bg.paste(shadow, (x - 30, y - 30), shadow)
    mask = Image.new("L", im.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, w - 1, im.height - 1), radius, fill=255)
    bg.paste(im, (x, y), mask)
    return im.height


def left(title, body, size, kicker=None, y=250):
    bg = BACKGROUND.copy()
    d = ImageDraw.Draw(bg)
    if kicker:
        x, f = 120, mt.font("Bold", 32)
        for ch in kicker:
            d.text((x, y - 56), ch, font=f, fill=mt.YELLOW)
            x += d.textlength(ch, font=f) + 7
    for line in title:
        d.text((118, y), line, font=mt.font("Bold", size), fill=mt.WHITE)
        y += round(size * 1.13)
    d.rectangle((122, y + 40, 252, y + 48), fill=mt.YELLOW)
    f, y = mt.font("Light", 42), y + 96
    for line in mt.wrap(d, body, f, 660):
        d.text((120, y), line, font=f, fill=mt.SUB)
        y += 55
    logo = Image.open(BRAND / "logo/kesso247-logo@2x.png").convert("RGBA").resize((220, 84), Image.LANCZOS)
    bg.paste(logo, (24, H - 24 - 84), logo)
    return bg


def label(bg, text, cx, y):
    d, f = ImageDraw.Draw(bg), mt.font("Regular", 34)
    d.text((cx - d.textlength(text, font=f) / 2, y), text, font=f, fill=mt.WHITE)


cover = left(["K247", "Control", "Panel"], "One icon in the top menu for the settings of every Kesso247 mod you have.", 124, y=180)
card(cover, "window", 860, 240, 1000)

one = left(["All your mods", "in one list"], "The list shows the Kesso247 mods you have installed that have settings. Click one to open "
           "its page. Change a setting, and it takes effect at once.", 88, "K247 CONTROL PANEL")
h = card(one, "top", 860, 120, 1000)
h2 = card(one, "list", 1120, 120 + h + 50, 480)
label(one, "Your mods", 1360, 120 + h + 50 + h2 + 12)

two = left(["Every setting", "explained"], "A short explanation is under each name, and hovering over a setting shows more. The "
           "chosen value is blue.", 88, "K247 CONTROL PANEL")
h = card(two, "clicks", 860, 250, 1000)
card(two, "choices", 860, 250 + h + 60, 1000)

for name, im in (("0", cover), ("1", cover), ("2", one), ("3", two)):
    im.save(OUT / f"{name}.png", optimize=True)
