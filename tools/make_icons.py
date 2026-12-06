"""
Draws the LegacyPilot mark: a brass diamond with a green core.

  Media/icon.tga   64 x 64, transparent, for the minimap button and the addon list
  Media/LegacyPilot.png  256 x 256, for the README
  <logo path>      400 x 400 project logo (optional argument)

Needs Pillow. Usage: python make_icons.py [path/to/logo.png]
"""
import os, sys
from PIL import Image, ImageDraw, ImageFont

INK = (15, 17, 19, 255)
BRASS = (184, 151, 90, 255)
PATINA = (111, 179, 162, 255)
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")


def diamond(draw, cx, cy, r, **kw):
    draw.polygon([(cx, cy - r), (cx + r, cy), (cx, cy + r), (cx - r, cy)], **kw)


def icon(path, size=64, scale=8):
    # draw big and shrink, that gives clean edges
    big = size * scale
    img = Image.new("RGBA", (big, big), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    c = big // 2
    diamond(d, c, c, int(big * 0.47), fill=INK)                 # dark plate so it reads on any minimap
    diamond(d, c, c, int(big * 0.47), outline=BRASS, width=int(big * 0.075))
    diamond(d, c, c, int(big * 0.19), fill=PATINA)
    img = img.resize((size, size), Image.LANCZOS)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img.save(path)  # uncompressed 32 bit TGA, which is what the client wants


def logo(path, size=400):
    img = Image.new("RGB", (size, size), INK[:3])
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, 21, size], fill=BRASS[:3])                   # the book spine
    d.rectangle([1, 1, size - 2, size - 2], outline=BRASS[:3], width=2)
    cx, cy = size // 2 + 10, 162
    diamond(d, cx, cy, 98, outline=BRASS[:3], width=10)
    diamond(d, cx, cy, 40, fill=PATINA[:3])
    font = None
    for f in ("C:/Windows/Fonts/georgiab.ttf", "C:/Windows/Fonts/georgia.ttf",
              "/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf"):
        if os.path.exists(f):
            font = ImageFont.truetype(f, 54)
            break
    text = "LegacyPilot"
    w = d.textlength(text, font=font)
    d.text((cx - w / 2, 292), text, font=font, fill=BRASS[:3])
    small = ImageFont.truetype(font.path, 20) if font else None
    sub = "for WoW: Forever"
    w = d.textlength(sub, font=small)
    d.text((cx - w / 2, 358), sub, font=small, fill=(134, 131, 126))
    img.save(path)


if __name__ == "__main__":
    icon(os.path.join(ROOT, "Media", "icon.tga"))
    icon(os.path.join(ROOT, "Media", "LegacyPilot.png"), size=256)
    print("Media/icon.tga and Media/LegacyPilot.png written")
    if len(sys.argv) > 1:
        logo(sys.argv[1])
        print(sys.argv[1], "written")
