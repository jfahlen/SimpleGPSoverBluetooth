import math
from PIL import Image, ImageDraw

S = 1024
SS = 4                      # supersampling factor
N = S * SS

def gradient(top, bottom):
    img = Image.new("RGB", (1, N))
    for y in range(N):
        t = y / (N - 1)
        img.putpixel((0, y), tuple(int(a + (b - a) * t) for a, b in zip(top, bottom)))
    return img.resize((N, N))

def draw_icon(bg_top, bg_bottom, pin, rune, arcs):
    img = gradient(bg_top, bg_bottom)
    d = ImageDraw.Draw(img)
    u = N / 1024.0

    # Location pin: circle head + tangent lines to a tip
    cx, cy, R, tip_y = 512 * u, 430 * u, 250 * u, 900 * u
    h = tip_y - cy
    a = math.asin(R / h)                     # half-angle at tip
    # tangent points on the circle
    tx = R * math.cos(a)
    ty = R * math.sin(a)
    d.ellipse([cx - R, cy - R, cx + R, cy + R], fill=pin)
    d.polygon([(cx - tx, cy + ty), (cx + tx, cy + ty), (cx, tip_y)], fill=pin)

    # Bluetooth rune inside the pin head
    sc = 150 * u
    def p(x, y): return (cx + x * sc, cy + y * sc)
    pts = [p(-0.55, -0.5), p(0.5, 0.5), p(0, 1.0), p(0, -1.0), p(0.5, -0.5), p(-0.55, 0.5)]
    w = int(44 * u)
    d.line(pts, fill=rune, width=w, joint="curve")
    for x, y in (pts[0], pts[-1]):
        d.ellipse([x - w / 2, y - w / 2, x + w / 2, y + w / 2], fill=rune)

    # Broadcast arcs on both sides of the pin head
    aw = int(38 * u)
    for i, r in enumerate((330, 410)):
        r *= u
        box = [cx - r, cy - r, cx + r, cy + r]
        span = 28 - i * 4
        for start in (-span, 180 - span):
            d.arc(box, start, start + 2 * span, fill=arcs, width=aw)
            # round caps
            for ang in (start, start + 2 * span):
                rr = r - aw / 2
                x = cx + rr * math.cos(math.radians(ang))
                y = cy + rr * math.sin(math.radians(ang))
                d.ellipse([x - aw / 2, y - aw / 2, x + aw / 2, y + aw / 2], fill=arcs)

    return img.resize((S, S), Image.LANCZOS)

out = "SimpleGPSoverBluetooth/Assets.xcassets/AppIcon.appiconset/"
draw_icon((40, 150, 255), (10, 70, 200), (255, 255, 255), (20, 110, 235), (255, 255, 255)).save(out + "AppIcon.png")
draw_icon((28, 32, 44), (8, 10, 16), (60, 160, 255), (12, 14, 22), (60, 160, 255)).save(out + "AppIcon-Dark.png")
draw_icon((0, 0, 0), (0, 0, 0), (255, 255, 255), (0, 0, 0), (200, 200, 200)).convert("L").save(out + "AppIcon-Tinted.png")
