"""Dentistry bot avatar: a white tooth with a small speech bubble on the site's pine.
Our own drawing; colours from app/javascript/app/index.css (pine, pine-strong, sand)."""

import sys

from PIL import Image, ImageDraw, ImageFilter

K = 4
W = 640 * K


def s(v):
    return int(round(v * K))


PINE, PINE_STRONG, SAND = (31, 111, 92), (23, 89, 74), (246, 241, 234)
rad = Image.radial_gradient("L").resize((W, W))
img = Image.composite(Image.new("RGB", (W, W), PINE_STRONG), Image.new("RGB", (W, W), (46, 140, 115)), rad)

# soft shadow under the tooth
sh = Image.new("RGBA", (W, W), (0, 0, 0, 0))
ImageDraw.Draw(sh).ellipse([s(205), s(505), s(435), s(545)], fill=(0, 30, 20, 90))
img.paste(sh.filter(ImageFilter.GaussianBlur(s(10))), (0, 0), sh.filter(ImageFilter.GaussianBlur(s(10))))

tooth = Image.new("RGBA", (W, W), (0, 0, 0, 0))
t = ImageDraw.Draw(tooth)
white = (255, 253, 251, 255)
# crown: two rounded lobes plus a body
t.ellipse([s(170), s(150), s(330), s(310)], fill=white)
t.ellipse([s(310), s(150), s(470), s(310)], fill=white)
t.rounded_rectangle([s(178), s(220), s(462), s(370)], radius=s(60), fill=white)
t.polygon([(s(255), s(225)), (s(320), s(200)), (s(385), s(225))], fill=white)
# roots
t.rounded_rectangle([s(195), s(330), s(300), s(520)], radius=s(48), fill=white)
t.rounded_rectangle([s(340), s(330), s(445), s(520)], radius=s(48), fill=white)
t.rectangle([s(230), s(330), s(410), s(420)], fill=white)
# the notch between the roots
t.ellipse([s(282), s(400), s(358), s(540)], fill=(0, 0, 0, 0))
t.rectangle([s(282), s(470), s(358), s(540)], fill=(0, 0, 0, 0))
img.paste(tooth, (0, 0), tooth)
d = ImageDraw.Draw(img, "RGBA")
# a gentle shine on the crown
d.arc([s(205), s(185), s(300), s(280)], 190, 260, fill=(220, 236, 230, 255), width=s(12))

# speech bubble: the bot talks (sign-in, reminders)
bx0, by0, bx1, by1 = 400, 90, 560, 200
d.rounded_rectangle([s(bx0), s(by0), s(bx1), s(by1)], radius=s(40), fill=SAND)
d.polygon([(s(430), s(190)), (s(415), s(235)), (s(470), s(195))], fill=SAND)
for i, x in enumerate((445, 480, 515)):
    d.ellipse([s(x - 11), s(145 - 11), s(x + 11), s(145 + 11)], fill=PINE)

img.resize((640, 640), Image.LANCZOS).save(sys.argv[1] if len(sys.argv) > 1 else "bot_avatar.png")
