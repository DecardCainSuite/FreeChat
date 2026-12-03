"""Free Chat button icons: white line icons on a transparent ground, 64x64 TGA (tinted in game with SetVertexColor).
Drawn at 256 px then reduced, line width 16 px at 256 (2 px at 32). Usage: python3 tools/make_icons.py Media/Buttons"""
import sys, os, math
from PIL import Image, ImageDraw

S = 256
W = 18                      # line width at 256

def new():
    im = Image.new("RGBA", (S, S), (255, 255, 255, 0))
    return im, ImageDraw.Draw(im)

def line(d, pts, w=W):
    d.line(pts, fill="white", width=w, joint="curve")
    for p in (pts[0], pts[-1]):
        d.ellipse([p[0] - w / 2, p[1] - w / 2, p[0] + w / 2, p[1] + w / 2], fill="white")

def ring(d, box, w=W): d.ellipse(box, outline="white", width=w)
def rrect(d, box, r, w=W): d.rounded_rectangle(box, r, outline="white", width=w)
def dot(d, c, r): d.ellipse([c[0] - r, c[1] - r, c[0] + r, c[1] + r], fill="white")
def arc(d, box, a0, a1, w=W): d.arc(box, a0, a1, fill="white", width=w)

def friends(d):
    ring(d, [52, 40, 128, 116]); arc(d, [22, 140, 158, 280], 180, 360)
    arc(d, [130, 44, 196, 112], 270, 90); arc(d, [150, 150, 236, 280], 270, 360)
def channels(d):
    rrect(d, [30, 50, 170, 150], 26); line(d, [(64, 150), (52, 190), (100, 150)])
    rrect(d, [110, 110, 226, 196], 24)
def voice(d):
    arc(d, [48, 44, 208, 204], 180, 360); line(d, [(48, 124), (48, 160)]); line(d, [(208, 124), (208, 160)])
    rrect(d, [38, 140, 84, 210], 14); rrect(d, [172, 140, 218, 210], 14)
def emote(d):
    ring(d, [36, 36, 220, 220]); dot(d, (98, 104), 13); dot(d, (158, 104), 13); arc(d, [80, 100, 176, 178], 20, 160)
def copy(d):
    rrect(d, [96, 92, 210, 220], 18); line(d, [(160, 92), (160, 60), (150, 48), (64, 48), (48, 60), (48, 164), (64, 176), (96, 176)])
def search(d):
    ring(d, [40, 40, 164, 164]); line(d, [(150, 150), (214, 214)], W + 4)
def settings(d):
    for k in range(8):
        a = k * math.pi / 4 + math.pi / 8
        line(d, [(128 + 60 * math.cos(a), 128 + 60 * math.sin(a)), (128 + 92 * math.cos(a), 128 + 92 * math.sin(a))], 34)
    d.ellipse([60, 60, 196, 196], fill="white")
    d.ellipse([100, 100, 156, 156], fill=(255, 255, 255, 0))
def bottom(d):
    line(d, [(128, 40), (128, 168)]); line(d, [(72, 116), (128, 172), (184, 116)]); line(d, [(56, 212), (200, 212)])
def lock(d):
    rrect(d, [52, 116, 204, 216], 18); arc(d, [82, 40, 174, 150], 180, 360); line(d, [(82, 95), (82, 118)]); line(d, [(174, 95), (174, 118)])
def rolls(d):
    rrect(d, [44, 44, 212, 212], 30)
    for c in ((92, 92), (164, 164), (164, 92), (92, 164), (128, 128)): dot(d, c, 14)
def mentions(d):
    ring(d, [88, 88, 168, 168]); arc(d, [32, 32, 224, 224], 60, 360)
    line(d, [(168, 128), (168, 150), (182, 168), (204, 166), (220, 146), (224, 128)])

ICONS = dict(friends=friends, channels=channels, voice=voice, emote=emote, copy=copy, search=search, settings=settings,
             bottom=bottom, lock=lock, rolls=rolls, mentions=mentions)

if __name__ == "__main__":
    out = sys.argv[1]
    os.makedirs(out, exist_ok=True)
    sheet = Image.new("RGBA", (70 * len(ICONS), 70), (30, 32, 36, 255))
    for i, (name, fn) in enumerate(ICONS.items()):
        im, d = new(); fn(d)
        im = im.resize((64, 64), Image.LANCZOS)
        im.save(os.path.join(out, name + ".tga"))
        sheet.paste(im, (i * 70 + 3, 3), im)
    sheet.save(os.path.join(os.path.dirname(os.path.abspath(__file__)), "icons_preview.png"))
