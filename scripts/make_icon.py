"""Draws QuestPin's 1024x1024 app icon (opaque PNG): sunset gradient, map grid, pin with a star."""
import math
import sys
from PIL import Image, ImageDraw, ImageFilter

S = 1024
out = sys.argv[1]

img = Image.new("RGB", (S, S))
top, mid, bot = (255, 122, 61), (255, 62, 165), (40, 10, 70)
px = img.load()
for y in range(S):
    t = y / (S - 1)
    if t < 0.5:
        a, b, k = top, mid, t / 0.5
    else:
        a, b, k = mid, bot, (t - 0.5) / 0.5
    row = tuple(int(a[i] + (b[i] - a[i]) * k) for i in range(3))
    for x in range(S):
        px[x, y] = row

d = ImageDraw.Draw(img, "RGBA")
# Map grid, tilted streets
for i in range(-S, 2 * S, 110):
    d.line([(i, 0), (i + 380, S)], fill=(255, 255, 255, 38), width=6)
    d.line([(0, i), (S, i - 260)], fill=(255, 255, 255, 30), width=5)

# Target ring under the pin
cx, cy = S // 2, 760
d.ellipse([cx - 230, cy - 70, cx + 230, cy + 70], outline=(41, 231, 225, 230), width=14)
d.ellipse([cx - 120, cy - 36, cx + 120, cy + 36], fill=(41, 231, 225, 110))

# Pin shadow
shadow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
sd = ImageDraw.Draw(shadow)
r = 230
pcx, pcy = S // 2, 390
sd.ellipse([pcx - r + 20, pcy - r + 30, pcx + r + 20, pcy + r + 30], fill=(0, 0, 0, 120))
sd.polygon([(pcx - 170 + 20, pcy + 160 + 30), (pcx + 170 + 20, pcy + 160 + 30), (pcx + 20, 770 + 30)], fill=(0, 0, 0, 120))
shadow = shadow.filter(ImageFilter.GaussianBlur(18))
img.paste(shadow, (0, 0), shadow)

d = ImageDraw.Draw(img, "RGBA")
d.polygon([(pcx - 170, pcy + 160), (pcx + 170, pcy + 160), (pcx, 770)], fill=(22, 6, 31))
d.ellipse([pcx - r, pcy - r, pcx + r, pcy + r], fill=(22, 6, 31))
d.ellipse([pcx - r + 26, pcy - r + 26, pcx + r - 26, pcy + r - 26], fill=(255, 79, 179))

# Five-point star
def star(cx, cy, outer, inner):
    pts = []
    for k in range(10):
        ang = -math.pi / 2 + k * math.pi / 5
        rad = outer if k % 2 == 0 else inner
        pts.append((cx + rad * math.cos(ang), cy + rad * math.sin(ang)))
    return pts

d.polygon(star(pcx, pcy + 8, 150, 62), fill=(255, 255, 255))
img.save(out, "PNG")
print("saved", out)
