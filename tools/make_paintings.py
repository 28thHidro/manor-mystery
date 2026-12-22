"""Tranh treo tường (chân dung không mặt, kiểu sơn dầu) và ảnh minh hoạ phần mở đầu.
Chạy: python3 tools/make_paintings.py"""
import numpy as np, math, os, random
import cairocffi as cairo
from make_textures import tile_noise
from PIL import Image, ImageFilter
D = os.path.join(os.path.dirname(__file__), '..', 'assets')

def surf(w, h):
    s = cairo.ImageSurface(cairo.FORMAT_ARGB32, w, h); return s, cairo.Context(s)

def to_np(s, w, h):
    return np.frombuffer(s.get_data(), np.uint8).reshape(h, w, 4)[..., [2, 1, 0]].astype(float) / 255

def painterly(img, seed, amount=0.07):
    h, w = img.shape[:2]
    n = tile_noise(h, w, 0.03, 4, seed); n2 = tile_noise(h, w, 0.25, 2, seed + 1)
    img = img * (1 + amount * n[..., None] + 0.04 * n2[..., None])
    yy, xx = np.mgrid[0:h, 0:w]; r = np.hypot((xx - w / 2) / w, (yy - h / 2) / h)
    img *= (1 - 0.9 * np.clip(r - 0.25, 0, 1) ** 1.5)[..., None]     # tối viền
    img = img * 0.92 + 0.06 * np.array([0.6, 0.45, 0.2])                # ố vàng véc-ni
    return np.clip(img, 0, 1)

def save(img, path, blur=0.6):
    Image.fromarray((img * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(blur)).save(path)

def portrait(name, bg, skin, hair, dress, seed, long_hair=True, man=False, faceless=True):
    W, H = 256, 320; s, c = surf(W * 2, H * 2); c.scale(2, 2)
    g = cairo.RadialGradient(W * 0.5, H * 0.35, 10, W * 0.5, H * 0.45, W * 0.9)
    g.add_color_stop_rgb(0, *[min(1, v * 1.6) for v in bg]); g.add_color_stop_rgb(1, *[v * 0.4 for v in bg])
    c.set_source(g); c.paint()
    cx, cy = W / 2, H * 0.36
    # tóc phía sau
    c.set_source_rgb(*hair)
    if long_hair:
        c.move_to(cx - 52, cy - 20); c.curve_to(cx - 70, cy + 80, cx - 60, cy + 140, cx - 40, cy + 150)
        c.line_to(cx + 40, cy + 150); c.curve_to(cx + 60, cy + 140, cx + 70, cy + 80, cx + 52, cy - 20); c.fill()
    # vai, áo
    c.set_source_rgb(*dress)
    c.move_to(cx - 110, H); c.curve_to(cx - 100, cy + 95, cx - 40, cy + 75, cx, cy + 78)
    c.curve_to(cx + 40, cy + 75, cx + 100, cy + 95, cx + 110, H); c.fill()
    # cổ
    c.set_source_rgb(*[v * 0.85 for v in skin]); c.rectangle(cx - 15, cy + 30, 30, 50); c.fill()
    if not man:
        c.set_source_rgb(*[min(1, v * 1.15) for v in dress])
        c.move_to(cx - 38, cy + 80); c.curve_to(cx - 10, cy + 110, cx + 10, cy + 110, cx + 38, cy + 80)
        c.set_line_width(5); c.stroke()
    # mặt (không có ngũ quan — kiểu tranh bị xoá mặt)
    c.save(); c.translate(cx, cy); c.scale(1, 1.28)
    gg = cairo.RadialGradient(-8, -10, 4, 0, 0, 44)
    gg.add_color_stop_rgb(0, *[min(1, v * 1.15) for v in skin]); gg.add_color_stop_rgb(1, *[v * 0.7 for v in skin])
    c.set_source(gg); c.arc(0, 0, 36, 0, 2 * math.pi); c.fill(); c.restore()
    if man:
        c.set_source_rgb(*hair); c.move_to(cx - 30, cy + 22); c.curve_to(cx - 20, cy + 62, cx + 20, cy + 62, cx + 30, cy + 22)
        c.curve_to(cx + 10, cy + 40, cx - 10, cy + 40, cx - 30, cy + 22); c.fill()
    # tóc phía trước
    c.set_source_rgb(*hair)
    c.move_to(cx - 40, cy + 5); c.curve_to(cx - 44, cy - 60, cx + 44, cy - 60, cx + 40, cy + 5)
    c.curve_to(cx + 20, cy - 30, cx - 20, cy - 34, cx - 40, cy + 5); c.fill()
    if not faceless:
        c.set_source_rgba(0.1, 0.06, 0.05, 0.85)
        for ex in (-13, 13):
            c.save(); c.translate(cx + ex, cy - 2); c.scale(1, 0.55); c.arc(0, 0, 5, 0, 2 * math.pi); c.fill(); c.restore()
        c.set_source_rgba(0.5, 0.18, 0.16, 0.8); c.move_to(cx - 8, cy + 26); c.curve_to(cx - 2, cy + 29, cx + 2, cy + 29, cx + 8, cy + 26); c.set_line_width(2.5); c.stroke()
    img = painterly(to_np(s, W * 2, H * 2), seed)
    save(img, os.path.join(D, 'paintings', name + '.png'), 0.3)

def blank_canvas():
    W, H = 256, 320; s, c = surf(W * 2, H * 2); c.scale(2, 2); c.set_source_rgb(0.62, 0.57, 0.48); c.paint()
    c.set_source_rgba(0.25, 0.2, 0.16, 0.35); c.set_line_width(1.5)
    cx, cy = W / 2, H * 0.36     # nét phác than chì: một bóng người mờ
    c.save(); c.translate(cx, cy); c.scale(1, 1.28); c.arc(0, 0, 36, 0, 2 * math.pi); c.restore(); c.stroke()
    c.move_to(cx - 110, H); c.curve_to(cx - 100, cy + 95, cx - 40, cy + 75, cx, cy + 78)
    c.curve_to(cx + 40, cy + 75, cx + 100, cy + 95, cx + 110, H); c.stroke()
    img = to_np(s, W * 2, H * 2); img *= (0.95 + 0.06 * tile_noise(H * 2, W * 2, 0.3, 2, 9)[..., None])
    save(np.clip(img, 0, 1), os.path.join(D, 'paintings', 'blank.png'), 0.4)

def landscape():
    W, H = 384, 256; s, c = surf(W * 2, H * 2); c.scale(2, 2)
    g = cairo.LinearGradient(0, 0, 0, H); g.add_color_stop_rgb(0, 0.16, 0.2, 0.26); g.add_color_stop_rgb(1, 0.42, 0.44, 0.42)
    c.set_source(g); c.paint()
    c.set_source_rgb(0.1, 0.12, 0.12)
    for i in range(14):
        x = i * 30 + random.Random(i).randint(-8, 8); h = 60 + random.Random(i + 9).randint(0, 50)
        c.move_to(x - 14, H * 0.78); c.line_to(x, H * 0.78 - h); c.line_to(x + 14, H * 0.78); c.fill()
    c.set_source_rgb(0.2, 0.19, 0.18); c.rectangle(150, 120, 90, 70); c.fill()
    c.move_to(140, 122); c.line_to(195, 92); c.line_to(250, 122); c.fill()
    c.set_source_rgb(0.9, 0.75, 0.4)
    for wx in (162, 187, 212):
        c.rectangle(wx, 140, 10, 14); c.fill()
    c.set_source_rgba(0.75, 0.78, 0.8, 0.35); c.rectangle(0, H * 0.7, W, H * 0.3); c.fill()
    save(painterly(to_np(s, W * 2, H * 2), 77), os.path.join(D, 'paintings', 'landscape.png'), 0.3)

random.seed(3)
portrait('model_1', (0.25, 0.12, 0.1), (0.85, 0.7, 0.6), (0.25, 0.15, 0.08), (0.35, 0.1, 0.12), 11)
portrait('model_2', (0.12, 0.18, 0.15), (0.8, 0.66, 0.56), (0.55, 0.4, 0.2), (0.2, 0.3, 0.25), 12)
portrait('model_3', (0.15, 0.13, 0.2), (0.82, 0.68, 0.6), (0.1, 0.08, 0.07), (0.25, 0.2, 0.4), 13)
portrait('model_4', (0.22, 0.18, 0.1), (0.84, 0.72, 0.62), (0.4, 0.22, 0.1), (0.15, 0.15, 0.18), 14, long_hair=False)
portrait('model_5', (0.1, 0.12, 0.18), (0.78, 0.65, 0.58), (0.75, 0.6, 0.35), (0.45, 0.4, 0.35), 15)
portrait('henri', (0.2, 0.15, 0.1), (0.8, 0.64, 0.52), (0.18, 0.12, 0.09), (0.08, 0.07, 0.08), 21, long_hair=False, man=True)
portrait('lena', (0.3, 0.26, 0.22), (0.9, 0.78, 0.68), (0.08, 0.06, 0.05), (0.85, 0.8, 0.7), 31, faceless=False)
blank_canvas(); landscape()

# ---------------- Ảnh minh hoạ mở đầu (ảnh cũ màu nâu đỏ) ----------------
def sepia(img, seed):
    lum = img.mean(-1, keepdims=True)
    out = lum * np.array([1.0, 0.82, 0.6]) + 0.04
    h, w = out.shape[:2]
    out *= (0.9 + 0.12 * tile_noise(h, w, 0.4, 2, seed)[..., None])
    yy, xx = np.mgrid[0:h, 0:w]; r = np.hypot((xx - w / 2) / w, (yy - h / 2) / h)
    out *= (1 - 1.1 * np.clip(r - 0.3, 0, 1))[..., None]
    scratches = (tile_noise(h, w, 0.5, 1, seed + 5) > 3.0)
    out[scratches] = out[scratches] * 0.5 + 0.4
    return np.clip(out, 0, 1)

def person(c, x, y, s, dress, long_hair=True):
    c.set_source_rgb(*dress)
    c.move_to(x - 22 * s, y); c.curve_to(x - 20 * s, y - 70 * s, x + 20 * s, y - 70 * s, x + 22 * s, y); c.fill()
    c.set_source_rgb(0.85, 0.75, 0.65); c.arc(x, y - 82 * s, 13 * s, 0, 2 * math.pi); c.fill()
    c.set_source_rgb(0.12, 0.1, 0.08)
    c.arc(x, y - 86 * s, 13.5 * s, math.pi, 2 * math.pi); c.fill()
    if long_hair:
        c.rectangle(x - 13.5 * s, y - 86 * s, 5 * s, 30 * s); c.fill(); c.rectangle(x + 8.5 * s, y - 86 * s, 5 * s, 30 * s); c.fill()

def page_siblings():
    W, H = 640, 400; s, c = surf(W, H)
    c.set_source_rgb(0.6, 0.6, 0.6); c.paint()
    c.set_source_rgb(0.35, 0.35, 0.35); c.rectangle(0, 280, W, 120); c.fill()
    c.set_source_rgb(0.45, 0.45, 0.45); c.rectangle(380, 90, 220, 190); c.fill()
    c.move_to(360, 95); c.line_to(490, 30); c.line_to(620, 95); c.fill()
    c.set_source_rgb(0.25, 0.25, 0.25)
    for wx in (405, 470, 535):
        c.rectangle(wx, 130, 30, 44); c.fill(); c.rectangle(wx, 200, 30, 44); c.fill()
    person(c, 230, 330, 1.6, (0.9, 0.9, 0.9))          # Lena
    person(c, 300, 330, 1.05, (0.3, 0.3, 0.3), False)  # Leon lúc nhỏ
    save(sepia(to_np(s, W, H), 1), os.path.join(D, 'prologue', 'p1_siblings.png'), 1.0)

def page_letters():
    W, H = 640, 400; s, c = surf(W, H); c.set_source_rgb(0.3, 0.3, 0.3); c.paint()
    r = random.Random(5)
    for i in range(9):
        c.save(); c.translate(320 + r.randint(-160, 160), 200 + r.randint(-90, 90)); c.rotate(r.uniform(-0.5, 0.5))
        c.set_source_rgb(0.85, 0.85, 0.82); c.rectangle(-90, -55, 180, 110); c.fill()
        c.set_source_rgb(0.4, 0.4, 0.4); c.set_line_width(1)
        for l in range(5):
            c.move_to(-70, -30 + l * 14); c.line_to(r.randint(20, 70), -30 + l * 14); c.stroke()
        c.set_source_rgb(0.55, 0.2, 0.2); c.rectangle(55, -48, 26, 30); c.fill()
        c.restore()
    save(sepia(to_np(s, W, H), 2), os.path.join(D, 'prologue', 'p2_letters.png'), 0.8)

def page_photo():
    W, H = 640, 400; s, c = surf(W, H); c.set_source_rgb(0.18, 0.17, 0.16); c.paint()
    c.save(); c.translate(320, 200); c.rotate(-0.06)
    c.set_source_rgb(0.92, 0.92, 0.9); c.rectangle(-120, -150, 240, 300); c.fill()
    c.set_source_rgb(0.55, 0.55, 0.55); c.rectangle(-104, -134, 208, 230); c.fill()
    person(c, 0, 96, 2.2, (0.95, 0.95, 0.95))
    c.set_source_rgb(0.2, 0.2, 0.2); c.select_font_face('serif'); c.set_font_size(22)
    c.move_to(-60, 130); c.show_text('Đà Lạt — 1953'); c.restore()
    save(sepia(to_np(s, W, H), 3), os.path.join(D, 'prologue', 'p3_photo.png'), 0.7)

def page_road():
    W, H = 640, 400; s, c = surf(W, H)
    g = cairo.LinearGradient(0, 0, 0, H); g.add_color_stop_rgb(0, 0.35, 0.35, 0.35); g.add_color_stop_rgb(1, 0.7, 0.7, 0.7)
    c.set_source(g); c.paint()
    r = random.Random(8)
    for layer, col in ((0, 0.5), (1, 0.38), (2, 0.25)):
        c.set_source_rgb(col, col, col)
        for i in range(24):
            x = i * 28 + r.randint(-10, 10); h = 50 + layer * 40 + r.randint(0, 40); base = 240 + layer * 50
            c.move_to(x - 12, base); c.line_to(x, base - h); c.line_to(x + 12, base); c.fill()
    c.set_source_rgb(0.2, 0.2, 0.2); c.move_to(250, H); c.curve_to(300, 330, 380, 300, 420, 260); c.line_to(440, 262); c.curve_to(400, 310, 360, 350, 380, H); c.fill()
    c.set_source_rgb(0.12, 0.12, 0.12); c.rectangle(395, 238, 60, 30); c.fill(); c.rectangle(405, 225, 40, 16); c.fill()
    c.set_source_rgba(1, 1, 0.9, 0.9); c.arc(398, 258, 4, 0, 2 * math.pi); c.fill()
    c.set_source_rgba(0.85, 0.85, 0.85, 0.35); c.rectangle(0, 180, W, 120); c.fill()
    save(sepia(to_np(s, W, H), 4), os.path.join(D, 'prologue', 'p4_road.png'), 1.0)

page_siblings(); page_letters(); page_photo(); page_road()
print('ok')
