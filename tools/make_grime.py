# Vết ố dưới phào mái và vệt ẩm/rêu chân tường (RGBA, dùng làm lớp phủ trong suốt)
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter
rng = np.random.default_rng(11)
W, H = 512, 256
OUT = "assets/textures/vn/"
def noise(s):
    n = rng.random((H, W)); return gaussian_filter(n, s, mode="wrap")
# vệt chảy từ trên xuống
x = np.arange(W)
streak = np.zeros(W)
for _ in range(40):
    c = rng.uniform(0, W); wdt = rng.uniform(2, 14); streak += rng.uniform(0.3, 1.0) * np.exp(-((x - c) ** 2) / (2 * wdt ** 2))
streak = np.clip(streak, 0, 1.2)
y = np.linspace(0, 1, H)[:, None]
length = 0.25 + 0.75 * gaussian_filter(rng.random(W), 6, mode="wrap")
length = (length - length.min()) / (np.ptp(length) + 1e-6) * 0.8 + 0.2
a = np.clip(streak[None, :] * np.clip(1 - y / length[None, :], 0, 1) ** 1.5, 0, 1)
a = a * 0.75 + np.clip(1 - y * 4.0, 0, 1) * 0.5
n = noise(3)
a = np.clip(a * (0.6 + 0.8 * (n - n.min()) / np.ptp(n)), 0, 1) * 0.55
rgb = np.stack([np.full((H, W), 52), np.full((H, W), 42), np.full((H, W), 32)], -1)
Image.fromarray(np.dstack([rgb, (a * 255)]).astype(np.uint8)).save(OUT + "grime_top.png")
# ẩm + rêu chân tường: đậm ở dưới, mép trên lởm chởm
n1 = noise(8); n1 = (n1 - n1.min()) / np.ptp(n1)
n2 = noise(2); n2 = (n2 - n2.min()) / np.ptp(n2)
edge = 0.35 + 0.45 * gaussian_filter(rng.random(W), 10, mode="wrap") * 2.0
yy = np.linspace(1, 0, H)[:, None]   # 1 ở trên, 0 ở dưới
a = np.clip((edge[None, :] - yy) * 3.0, 0, 1) * (0.55 + 0.45 * n2)
a = np.clip(a, 0, 1) * 0.42
moss = n1 > 0.55
r = np.where(moss, 62, 48); g = np.where(moss, 70, 42); b = np.where(moss, 40, 34)
Image.fromarray(np.dstack([r, g, b, a * 255]).astype(np.uint8)).save(OUT + "grime_base.png")
print("ok")
