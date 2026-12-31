#!/usr/bin/env python3
"""Draws the WSW badge (icon, logo, CurseForge avatar), the gear and the arrow. usage: make_icons.py repo_dir"""
import sys, os, math
from PIL import Image, ImageDraw, ImageFont
R = sys.argv[1]; F = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
def badge(S):
    k = 4; s = S * k
    im = Image.new("RGBA", (s, s)); d = ImageDraw.Draw(im); w = s // 28
    d.ellipse([w // 2, w // 2, s - 1 - w // 2, s - 1 - w // 2], fill=(18, 10, 10, 255), outline=(200, 150, 60, 255), width=w)
    # the motif: a speech bubble with a small sparkle, behind the letters
    c = (126, 74, 176, 255); x0, y0, x1, y1 = s * .2, s * .2, s * .8, s * .68
    d.rounded_rectangle([x0, y0, x1, y1], s * .11, fill=c)
    d.polygon([(s * .34, y1 - 2), (s * .52, y1 - 2), (s * .32, s * .82)], fill=c)
    def star(cx, cy, r, col):
        d.polygon([(cx + (r if i % 2 == 0 else r * .3) * math.cos(math.pi / 4 * i), cy + (r if i % 2 == 0 else r * .3) * math.sin(math.pi / 4 * i)) for i in range(8)], fill=col)
    star(s * .7, s * .79, s * .07, (252, 211, 77, 255))
    f = ImageFont.truetype(F, int(s * .235))
    d.text((s * .5, s * .445), "WSW", font=f, fill=(252, 211, 77, 255), anchor="mm", stroke_width=max(1, s // 90), stroke_fill=(18, 10, 10, 255))
    return im.resize((S, S), Image.LANCZOS)
def gear(S):
    s = S * 8; im = Image.new("RGBA", (s, s)); d = ImageDraw.Draw(im); c = s / 2
    for i in range(8):
        a = math.pi / 4 * i; p = lambda r, o: (c + r * math.cos(a) - o * math.sin(a), c + r * math.sin(a) + o * math.cos(a))
        d.polygon([p(s * .2, -s * .09), p(s * .46, -s * .065), p(s * .46, s * .065), p(s * .2, s * .09)], fill="white")
    d.ellipse([c - s * .33, c - s * .33, c + s * .33, c + s * .33], fill="white")
    d.ellipse([c - s * .14, c - s * .14, c + s * .14, c + s * .14], fill=(0, 0, 0, 0))
    return im.resize((S, S), Image.LANCZOS)
def arrow(S, edge):
    """the fill in grey (the game colours it), or only the white and black outline"""
    s = S * 4; im = Image.new("RGBA", (s, s)); d = ImageDraw.Draw(im)
    pts = [(x * s, y * s) for x, y in [(.36, .08), (.64, .08), (.64, .48), (.88, .48), (.5, .94), (.12, .48), (.36, .48)]]
    if edge:
        d.line(pts + pts[:2], fill=(30, 18, 2, 255), width=s // 14, joint="curve"); d.line(pts + pts[:2], fill=(255, 255, 255, 255), width=s // 40, joint="curve")
    else:
        d.polygon(pts, fill=(205, 205, 205, 255)); d.polygon([(.36 * s, .08 * s), (.5 * s, .08 * s), (.5 * s, .94 * s), (.12 * s, .48 * s), (.36 * s, .48 * s)], fill=(255, 255, 255, 255))
    return im.resize((S, S), Image.LANCZOS)
def glow(S):
    im = Image.new("RGBA", (S, S)); c = (S - 1) / 2
    for y in range(S):
        for x in range(S):
            r = min(1, math.hypot(x - c, y - c) / c); im.putpixel((x, y), (255, 255, 255, int(255 * (1 - r) ** 1.7)))
    return im
M = R + "/WSW/Media/"; os.makedirs(R + "/docs", exist_ok=True)
badge(64).save(M + "Icon.tga"); badge(256).save(M + "Logo.tga"); gear(64).save(M + "gear.tga"); arrow(128, False).save(M + "arrow.tga"); arrow(128, True).save(M + "arrow-edge.tga"); glow(128).save(M + "glow.tga")
badge(256).save(R + "/docs/logo.png"); badge(400).save(R + "/curseforge-avatar.png")
