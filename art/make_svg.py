"""Builds every Deep Dive picture as a small SVG: 18 shop item icons, the game icon and
two thumbnails. Text is turned into shapes so it looks the same everywhere.
Run: python3 art/make_svg.py   (writes art/svg/*.svg; art/render.js turns them into PNG)"""
import os, random, math
from fontTools.ttLib import TTFont
from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen

FONT = "/usr/share/fonts/opentype/inter/InterDisplay-Black.otf"
F = TTFont(FONT); GS = F.getGlyphSet(); CMAP = F.getBestCmap()
UPM = F["head"].unitsPerEm; CAP = F["OS/2"].sCapHeight
OUT = "#14123a"
_id = [0]
def nid():
    _id[0] += 1; return "i%d" % _id[0]

def tpath(text):
    pen = SVGPathPen(GS, ntos=lambda v: str(int(round(v)))); x = 0
    for ch in text:
        g = CMAP[ord(ch)]; GS[g].draw(TransformPen(pen, (1, 0, 0, 1, x, 0))); x += GS[g].width
    return pen.getCommands(), x

def label(text, cx, cy, size, fill="#fff", sw=None, maxw=None, shadow=True, left=False):
    d, w = tpath(text); s = size / UPM
    if maxw and w * s > maxw: s = maxw / w
    sw = sw if sw is not None else size * 0.2
    x0 = cx if left else cx - w * s / 2; y = cy + CAP * s / 2; i = nid()
    o = '<defs><path id="%s" d="%s"/></defs>' % (i, d)
    if shadow:
        o += '<use href="#%s" transform="translate(%.1f,%.1f) scale(%.4f,-%.4f)" fill="#0a0a28" stroke="#0a0a28" stroke-width="%d" stroke-linejoin="round"/>' % (i, x0, y + s * UPM * 0.09, s, s, sw / s)
    o += '<use href="#%s" transform="translate(%.1f,%.1f) scale(%.4f,-%.4f)" fill="%s" stroke="%s" stroke-width="%d" stroke-linejoin="round" paint-order="stroke"/>' % (i, x0, y, s, s, fill, OUT, sw / s)
    return o

def S(w=8): return 'class="o" stroke-width="%s"' % w

def fish(cx, cy, L, body, belly, fin, flip=False, stripes=False):
    H = L * 0.62; O = max(3, L * 0.035); c = nid(); f = lambda v: "%.0f" % v
    g = '<g transform="translate(%s,%s) scale(%s,1)">' % (f(cx), f(cy), -1 if flip else 1)
    def poly(p): return '<polygon points="%s" fill="%s" %s/>' % (" ".join("%s,%s" % (f(x * L), f(y * H)) for x, y in p), fin, S(f(O)))
    g += poly([(-.33, 0), (-.62, -.42), (-.55, 0), (-.62, .42)]) + poly([(-.12, -.4), (.02, -.78), (.2, -.38)]) + poly([(-.05, .38), (0, .68), (.16, .36)])
    rx, ry = L * .44, H * .5
    g += '<clipPath id="%s"><ellipse cx="%s" rx="%s" ry="%s"/></clipPath>' % (c, f(L * .02), f(rx), f(ry))
    g += '<ellipse cx="%s" rx="%s" ry="%s" fill="%s"/><g clip-path="url(#%s)">' % (f(L * .02), f(rx), f(ry), body, c)
    g += '<ellipse cx="0" cy="%s" rx="%s" ry="%s" fill="%s"/>' % (f(H * .51), f(L * .6), f(H * .39), belly)
    if stripes:
        for k in (-.18, .04): g += '<rect x="%s" y="%s" width="%s" height="%s" fill="#fff"/>' % (f(k * L), f(-H), f(L * .11), f(2 * H))
    g += "</g>"
    g += '<ellipse cx="%s" rx="%s" ry="%s" fill="none" %s/>' % (f(L * .02), f(rx), f(ry), S(f(O)))
    ex, ey, er = L * .25, -H * .12, L * .085
    g += '<circle cx="%s" cy="%s" r="%s" fill="#fff" %s/><circle cx="%s" cy="%s" r="%s" fill="%s"/><circle cx="%s" cy="%s" r="%s" fill="#fff"/>' % (
        f(ex), f(ey), f(er), S(f(O * .8)), f(ex + er * .15), f(ey), f(er * .58), OUT, f(ex + er * .35), f(ey - er * .3), f(er * .2))
    g += '<ellipse cx="%s" cy="%s" rx="%s" ry="%s" fill="#ff7fa0" opacity=".75"/>' % (f(L * .2), f(H * .16), f(L * .065), f(H * .07))
    g += '<path d="M%s,%s q%s,%s %s,0" fill="none" %s/>' % (f(L * .27), f(H * .2), f(L * .06), f(H * .14), f(L * .12), S(f(O * .8)))
    return g + "</g>"

def glow(cx, cy, r, col):
    gi = nid()
    return ('<radialGradient id="%s"><stop offset="0" stop-color="%s" stop-opacity=".75"/><stop offset="1" stop-color="%s" stop-opacity="0"/></radialGradient>'
            '<circle cx="%d" cy="%d" r="%d" fill="url(#%s)"/>' % (gi, col, col, cx, cy, r, gi))

def bubbles(w, h, n, seed):
    random.seed(seed); o = '<g fill="#fff" fill-opacity=".12" stroke="#fff" stroke-opacity=".65">'
    for _ in range(n):
        r = random.uniform(.006, .022) * w; x = random.uniform(0, w); y = random.uniform(0, h)
        o += '<circle cx="%d" cy="%d" r="%d" stroke-width="%d"/>' % (x, y, r, max(2, r / 5))
    return o + "</g>"

def sea(w, h, top="#46d7eb", bot="#081e5a", rays=7, seed=4):
    i = nid(); random.seed(seed)
    o = '<linearGradient id="%s" x2="0" y2="1"><stop offset="0" stop-color="%s"/><stop offset="1" stop-color="%s"/></linearGradient><rect width="%d" height="%d" fill="url(#%s)"/>' % (i, top, bot, w, h, i)
    o += '<g fill="#fff" opacity=".08">'
    for _ in range(rays):
        x = random.uniform(.05, .95) * w; ww = random.uniform(.03, .08) * w
        o += '<polygon points="%d,0 %d,0 %d,%d %d,%d"/>' % (x, x + ww, x + ww * 2.2 - .25 * w, h, x - ww * 1.2 - .25 * w, h)
    return o + "</g>"

def chest(cx, cy, w):
    k = w / 300.0
    o = '<g transform="translate(%d,%d) scale(%.3f)">' % (cx, cy, k)
    o += '<g fill="#ffd23c" %s>' % S(7) + "".join('<circle cx="%d" cy="-126" r="26"/>' % x for x in (-95, -45, 5, 55, 100)) + "</g>"
    o += '<path d="M-150,-40 q0,-90 150,-90 q150,0 150,90z" fill="#b06a30" %s/>' % S(10)
    o += '<rect x="-150" y="-40" width="300" height="150" rx="14" fill="#8f5526" %s/>' % S(10)
    o += '<rect x="-150" y="-40" width="300" height="24" fill="#ffd23c" %s/><rect x="-20" y="-58" width="40" height="64" rx="8" fill="#ffd23c" %s/>' % (S(8), S(8))
    return o + "</g>"

def svg(w, h, body): return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 %d %d" width="%d" height="%d"><style>.o{stroke:%s;stroke-linejoin:round;stroke-linecap:round}</style>%s</svg>' % (w, h, w, h, OUT, body)

# ---------- shop item icons (512 x 512; Roblox crops them to a circle) ----------
def coin(x, y, r):
    d, w = tpath("$"); s = r * 1.15 / UPM
    return ('<circle cx="%d" cy="%d" r="%d" fill="#ffd23c" %s/><circle cx="%d" cy="%d" r="%d" fill="none" stroke="#e39a00" stroke-width="%d"/>'
            '<path d="%s" transform="translate(%.1f,%.1f) scale(%.4f,-%.4f)" fill="#b36b00"/>') % (x, y, r, S(8), x, y, r * .74, max(3, r * .08), d, x - w * s / 2, y + CAP * s / 2, s, s)

def dumbbell():
    o = '<rect x="96" y="196" width="320" height="34" rx="12" fill="#c9cede" %s/>' % S()
    for x, hh in ((112, 190), (160, 130)): o += '<rect x="%d" y="%d" width="46" height="%d" rx="14" fill="#3a3f5c" %s/>' % (x, 213 - hh / 2, hh, S())
    for x, hh in ((354, 190), (306, 130)): o += '<rect x="%d" y="%d" width="46" height="%d" rx="14" fill="#3a3f5c" %s/>' % (x, 213 - hh / 2, hh, S())
    return o

SYM = {
 "DoubleCash": lambda: coin(196, 236, 78) + coin(316, 190, 92),
 "DoubleLuck": lambda: '<path d="M256,230 q10,70 44,96" fill="none" stroke="#1f8f45" stroke-width="16" stroke-linecap="round"/><g fill="#3ddc6a" %s>' % S() + "".join('<circle cx="%d" cy="%d" r="58"/>' % p for p in ((208, 162), (304, 162), (208, 250), (304, 250))) + '</g><circle cx="256" cy="206" r="60" fill="#3ddc6a"/><g fill="#9bf5b4">' + "".join('<circle cx="%d" cy="%d" r="16"/>' % p for p in ((192, 146), (288, 146))) + "</g>",
 "DoubleLungs": lambda: '<rect x="240" y="96" width="32" height="110" rx="10" fill="#ffc2cf" %s/><g fill="#ff7f9c" %s><path d="M240,168 C190,140 124,226 132,300 C138,344 200,336 240,300z"/><path d="M272,168 C322,140 388,226 380,300 C374,344 312,336 272,300z"/></g><g fill="#ffb3c4"><ellipse cx="176" cy="250" rx="14" ry="30"/><ellipse cx="336" cy="250" rx="14" ry="30"/></g>' % (S(), S()),
 "AutoTrain": lambda: '<line x1="256" y1="92" x2="256" y2="130" %s/><circle cx="256" cy="86" r="18" fill="#ff5a5a" %s/><rect x="118" y="182" width="36" height="70" rx="12" fill="#8d95b3" %s/><rect x="358" y="182" width="36" height="70" rx="12" fill="#8d95b3" %s/><rect x="146" y="126" width="220" height="184" rx="40" fill="#dfe4f2" %s/><circle cx="210" cy="200" r="32" fill="#2ee6ff" %s/><circle cx="302" cy="200" r="32" fill="#2ee6ff" %s/><rect x="206" y="258" width="100" height="24" rx="10" fill="#3a3f5c"/>' % (S(), S(), S(), S(), S(), S(), S()),
 "BigNet": lambda: '<line x1="300" y1="250" x2="392" y2="330" stroke="%s" stroke-width="40" stroke-linecap="round"/><line x1="300" y1="250" x2="392" y2="330" stroke="#b06a30" stroke-width="24" stroke-linecap="round"/><clipPath id="nt"><circle cx="218" cy="190" r="110"/></clipPath><circle cx="218" cy="190" r="110" fill="#fff" fill-opacity=".28"/><g clip-path="url(#nt)" stroke="#fff" stroke-width="7">' % OUT + "".join('<line x1="%d" y1="60" x2="%d" y2="320"/><line x1="90" y1="%d" x2="350" y2="%d"/>' % (x, x, x - 28, x - 28) for x in range(118, 340, 40)) + '</g><circle cx="218" cy="190" r="110" fill="none" stroke="%s" stroke-width="30"/><circle cx="218" cy="190" r="110" fill="none" stroke="#ffd23c" stroke-width="14"/>' % OUT,
 "BiggerAquarium": lambda: '<rect x="96" y="116" width="320" height="200" rx="22" fill="#bfefff" %s/><rect x="100" y="160" width="312" height="152" rx="16" fill="#3aa8ff"/><rect x="84" y="96" width="344" height="36" rx="12" fill="#3a3f5c" %s/><rect x="100" y="284" width="312" height="28" fill="#f2d58a"/>' % (S(), S()) + fish(200, 222, 120, "#ff9326", "#ffe19a", "#ff5f26", stripes=True) + fish(332, 250, 76, "#c67bff", "#ecd0ff", "#8a3ff0", flip=True) + '<rect x="96" y="116" width="320" height="200" rx="22" fill="none" %s/>' % S(),
 "VIP": lambda: '<path d="M116,300 L96,140 L182,214 L256,96 L330,214 L416,140 L396,300z" fill="#ffd23c" %s/><rect x="116" y="286" width="280" height="40" rx="10" fill="#ffb300" %s/><circle cx="256" cy="232" r="24" fill="#ff4f7a" %s/><circle cx="170" cy="258" r="16" fill="#35d0ff" %s/><circle cx="342" cy="258" r="16" fill="#35d0ff" %s/><g fill="#fff5c2" %s><circle cx="96" cy="136" r="18"/><circle cx="256" cy="92" r="18"/><circle cx="416" cy="136" r="18"/></g>' % (S(), S(), S(6), S(6), S(6), S(6)),
 "TrainX25": dumbbell, "TrainX50": dumbbell, "TrainX100": dumbbell,
 "StarterPack": lambda: '<rect x="132" y="186" width="248" height="150" rx="14" fill="#ff4f5e" %s/><rect x="112" y="140" width="288" height="64" rx="14" fill="#ff6b78" %s/><rect x="232" y="140" width="48" height="196" fill="#ffd23c" %s/><g fill="#ffd23c" %s><path d="M256,140 C210,60 130,90 176,140z"/><path d="M256,140 C302,60 382,90 336,140z"/></g>' % (S(), S(), S(), S()),
 "CashSmall": lambda: coin(196, 250, 62) + coin(316, 250, 62) + coin(256, 164, 62),
 "CashMedium": lambda: '<path d="M210,130 L190,84 L232,100 L256,74 L280,100 L322,84 L302,130z" fill="#c98a4b" %s/><path d="M204,130 h104 C420,200 420,340 256,340 C92,340 92,200 204,130z" fill="#c98a4b" %s/><rect x="198" y="120" width="116" height="26" rx="10" fill="#ffd23c" %s/>' % (S(), S(), S()) + coin(256, 244, 58),
 "CashHuge": lambda: chest(256, 236, 290),
 "MoneyBoost": lambda: '<rect x="238" y="62" width="36" height="34" rx="8" fill="#3a3f5c" %s/><circle cx="256" cy="212" r="124" fill="#fff" %s/><circle cx="256" cy="212" r="96" fill="#e9f6ff"/><path d="M256,212 V140 M256,212 L306,244" fill="none" stroke="%s" stroke-width="16" stroke-linecap="round"/><circle cx="256" cy="212" r="12" fill="#ff4f5e"/>' % (S(), S(12), OUT) + coin(366, 292, 52),
 "LuckPotion": lambda: '<rect x="226" y="84" width="60" height="80" fill="#e8fbff" %s/><circle cx="256" cy="232" r="104" fill="#e8fbff" %s/><clipPath id="pt"><circle cx="256" cy="232" r="92"/></clipPath><rect x="150" y="212" width="212" height="130" fill="#3ddc6a" clip-path="url(#pt)"/><g fill="#c9ffd9"><circle cx="220" cy="262" r="14"/><circle cx="286" cy="286" r="10"/><circle cx="296" cy="244" r="8"/></g><rect x="212" y="64" width="88" height="34" rx="10" fill="#b06a30" %s/>' % (S(), S(), S()),
 "SkipRebirth": lambda: '<g fill="none" stroke="%s" stroke-width="56" stroke-linecap="round"><path d="M160,196 A100,100 0 0 1 340,160"/><path d="M352,232 A100,100 0 0 1 172,268"/></g><g fill="none" stroke="#fff" stroke-width="34" stroke-linecap="round"><path d="M160,196 A100,100 0 0 1 340,160"/><path d="M352,232 A100,100 0 0 1 172,268"/></g><polygon points="300,150 392,128 366,216" fill="#fff" %s/><polygon points="212,278 120,300 146,212" fill="#fff" %s/>' % (OUT, S(10), S(10)),
 "AirRefill": lambda: "".join('<circle cx="%d" cy="%d" r="%d" fill="#fff" fill-opacity=".3" stroke="#fff" stroke-width="%d"/><ellipse cx="%d" cy="%d" rx="%d" ry="%d" fill="#fff" transform="rotate(-35 %d %d)"/>' % (x, y, r, r * .11, x - r * .4, y - r * .45, r * .22, r * .12, x - r * .4, y - r * .45) for x, y, r in ((236, 220, 106), (366, 130, 46), (140, 110, 34), (378, 300, 26))),
}
# key: (file name, label, light colour, base colour, dark colour)
ITEMS = {
 "DoubleCash": ("pass-2x-cash", "2x", "#9bf0a8", "#35b85a", "#0d5a2a"),
 "DoubleLuck": ("pass-2x-luck", "2x", "#9fe3ff", "#2f8fe0", "#12357a"),
 "DoubleLungs": ("pass-2x-lungs", "2x", "#b5f2ff", "#27b3d6", "#0b4a6e"),
 "AutoTrain": ("pass-auto-train", "AUTO", "#ffe08a", "#ff9a2e", "#8a3a00"),
 "BigNet": ("pass-big-net", "x3", "#9fe3ff", "#2f8fe0", "#12357a"),
 "BiggerAquarium": ("pass-bigger-aquarium", "+6", "#d6b3ff", "#9a55f0", "#3c1680"),
 "VIP": ("pass-vip", "VIP", "#e2b8ff", "#a04cf5", "#3a0f7a"),
 "TrainX25": ("pass-x25-station", "x25", "#9fd0ff", "#3c96ff", "#123a8a"),
 "TrainX50": ("pass-x50-station", "x50", "#dab0ff", "#aa5aff", "#3c1680"),
 "TrainX100": ("pass-x100-station", "x100", "#ffb0a8", "#ff4f5a", "#7a0f1e"),
 "StarterPack": ("product-starter-pack", "STARTER", "#9fe3ff", "#2f8fe0", "#12357a"),
 "CashSmall": ("product-handful-of-cash", "CASH", "#9bf0a8", "#35b85a", "#0d5a2a"),
 "CashMedium": ("product-bag-of-cash", "BAG", "#9bf0a8", "#2fae6a", "#0b5038"),
 "CashHuge": ("product-treasure-vault", "VAULT", "#ffe9a0", "#f2a81e", "#7a4500"),
 "MoneyBoost": ("product-2x-cash-boost", "2x CASH", "#9bf0a8", "#35b85a", "#0d5a2a"),
 "LuckPotion": ("product-luck-potion", "x3 LUCK", "#d6b3ff", "#9a55f0", "#3c1680"),
 "SkipRebirth": ("product-skip-rebirth", "SKIP", "#ffb0c8", "#ff4f8a", "#7a0f3c"),
 "AirRefill": ("product-air-refill", "AIR", "#b5f2ff", "#27b3d6", "#0b4a6e"),
}
def item(key):
    name, text, c0, c1, c2 = ITEMS[key]; g = nid()
    b = '<radialGradient id="%s" cx=".5" cy=".4" r=".75"><stop offset="0" stop-color="%s"/><stop offset=".55" stop-color="%s"/><stop offset="1" stop-color="%s"/></radialGradient><rect width="512" height="512" fill="url(#%s)"/>' % (g, c0, c1, c2, g)
    b += '<path fill="#fff" opacity=".1" d="' + "".join('M256,210L%d,%d %d,%dz' % (256 + 600 * math.cos(a), 210 + 600 * math.sin(a), 256 + 600 * math.cos(a + .2), 210 + 600 * math.sin(a + .2)) for a in [i * math.pi / 6 for i in range(12)]) + '"/>'
    b += SYM[key]() + label(text, 256, 408, 118, "#ffe13c" if text[0] in "x2+" else "#fff", sw=26, maxw=360)
    return name, svg(512, 512, b)

# ---------- game icon and thumbnails ----------
def icon():
    b = sea(512, 512, rays=5) + bubbles(512, 512, 16, 3)
    b += fish(86, 366, 96, "#5aa9ff", "#c8e8ff", "#2f6ae0", flip=True)
    b += fish(262, 190, 400, "#ff9326", "#ffe19a", "#ff5f26", stripes=True)
    b += label("DEEP", 256, 372, 112, "#ffe13c", sw=24) + label("DIVE", 256, 460, 112, "#fff", sw=24)
    return svg(512, 512, b)

def thumb1():
    W, H = 1920, 1080
    b = sea(W, H) + glow(1750, 130, 237, "#ffe66b") + glow(220, 950, 237, "#c67bff") + bubbles(W, H, 34, 7)
    b += fish(1750, 130, 250, "#ffd23c", "#fff3b8", "#ffab1e", flip=True)
    b += fish(1400, 420, 780, "#ff9326", "#ffe19a", "#ff5f26", stripes=True)
    b += fish(220, 950, 250, "#c67bff", "#ecd0ff", "#8a3ff0") + fish(950, 970, 250, "#5aa9ff", "#c8e8ff", "#2f6ae0")
    gi = nid()
    b += '<radialGradient id="%s"><stop offset="0" stop-color="#ffe66b" stop-opacity=".7"/><stop offset="1" stop-color="#ffe66b" stop-opacity="0"/></radialGradient><circle cx="1535" cy="900" r="330" fill="url(#%s)"/>' % (gi, gi)
    b += chest(1535, 920, 300)
    b += label("DEEP", 480, 230, 300, "#ffe13c", sw=58) + label("DIVE", 480, 500, 300, "#fff", sw=58)
    b += label("CATCH RARE CREATURES!", 490, 740, 80, "#7dffb0", sw=20, maxw=880)
    return svg(W, H, b)

def thumb2():
    W, H = 1920, 1080
    b = sea(W, H, top="#2a5fd0", bot="#05051e", rays=5, seed=9) + glow(1560, 250, 399, "#3ddc6a") + glow(1420, 580, 304, "#ff5f8f") + glow(1690, 760, 361, "#35d0ff") + glow(1190, 950, 218, "#ffe66b") + glow(1420, 960, 190, "#c67bff") + bubbles(W, H, 30, 12)
    b += fish(1560, 250, 420, "#3ddc6a", "#c9ffd9", "#1f9f48", flip=True)
    b += fish(1420, 580, 320, "#ff5f8f", "#ffd0de", "#d92a62")
    b += fish(1690, 760, 380, "#35d0ff", "#d0f6ff", "#1a86d6", flip=True)
    b += fish(1190, 950, 230, "#ffd23c", "#fff3b8", "#ffab1e") + fish(1420, 960, 200, "#c67bff", "#ecd0ff", "#8a3ff0", flip=True)
    b += label("TRAIN", 90, 190, 230, "#ffe13c", sw=46, left=True) + label("DIVE DEEPER", 90, 440, 230, "#fff", sw=46, left=True, maxw=1080)
    b += label("FILL YOUR AQUARIUM", 90, 680, 230, "#7dffb0", sw=46, left=True, maxw=1080)
    b += label("7 WORLDS  77 CREATURES", 90, 900, 110, "#fff", sw=24, left=True, maxw=880)
    return svg(W, H, b)

if __name__ == "__main__":
    out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "svg"); os.makedirs(out, exist_ok=True)
    files = dict(item(k) for k in ITEMS); files.update({"icon-512": icon(), "thumbnail-1": thumb1(), "thumbnail-2": thumb2()})
    for n, s in files.items():
        open(os.path.join(out, n + ".svg"), "w").write(s); print(n, len(s))
