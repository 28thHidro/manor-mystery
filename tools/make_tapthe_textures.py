"""Texture khu tập thể cũ Hà Nội (tự sinh, CC0)."""
import numpy as np, cv2
OUT = "assets/textures/vn"
rng = np.random.default_rng(11)
S = 512
def noise(h, w, s, oct=4):
    a = np.zeros((h, w), np.float32)
    for o in range(oct):
        k = max(2, int(s / 2 ** o))
        n = rng.random((h // k + 2, w // k + 2)).astype(np.float32)
        a += cv2.resize(n, (w + 2 * k, h + 2 * k), interpolation=cv2.INTER_CUBIC)[k:k + h, k:k + w] / 2 ** o
    a -= a.min(); return a / a.max()
def tile(img):
    h, w = img.shape[:2]
    sh = np.roll(np.roll(img, h // 2, 0), w // 2, 1)
    y = np.abs(np.linspace(-1, 1, h))[:, None]; x = np.abs(np.linspace(-1, 1, w))[None, :]
    m = np.clip(np.maximum(x, y) * 1.6 - 0.6, 0, 1)[..., None]
    return img * (1 - m) + sh * m
def save(n, img, paint=True):
    img = np.clip(img, 0, 255).astype(np.uint8)
    if paint:
        img = cv2.bilateralFilter(img, 7, 35, 5)
    cv2.imwrite(f"{OUT}/{n}.png", cv2.cvtColor(img, cv2.COLOR_RGB2BGR))
def streaks(h, w, n, strength):
    """vệt ố chảy dọc từ trên xuống"""
    m = np.zeros((h, w), np.float32)
    for _ in range(n):
        x = rng.integers(0, w); ln = rng.integers(h // 4, h); wd = rng.integers(3, 18)
        col = np.zeros((h,), np.float32); col[:ln] = np.linspace(1, 0, ln) ** 0.7
        m[:, max(0, x - wd):x + wd] += col[:, None] * rng.uniform(0.3, 1)
    m = cv2.GaussianBlur(m, (0, 0), 4)
    return np.clip(m * strength, 0, 1)
# gạch hoa 20cm vàng trắng: 512px = 0.8m -> 4x4 viên
c = S // 4; img = np.zeros((S, S, 3), np.float32)
y, x = np.mgrid[0:c, 0:c] / c - 0.5
r = np.sqrt(x ** 2 + y ** 2)
petal = (np.abs(np.sin(np.arctan2(y, x) * 4)) * 0.22 + 0.1 > r) & (r > 0.06)
corner = (np.minimum(np.abs(np.abs(x) - 0.5), np.abs(np.abs(y) - 0.5)) < 0.06) | ((np.abs(np.abs(x) - 0.5) < 0.18) & (np.abs(np.abs(y) - 0.5) < 0.18))
diamond = (np.abs(np.abs(x) + np.abs(y) - 0.36) < 0.025)
base = np.zeros((c, c, 3)); base[:] = (226, 214, 186)
base[petal] = (206, 150, 40); base[corner] = (176, 120, 40); base[diamond] = (120, 80, 40)
base[r <= 0.06] = (150, 50, 30)
for i in range(4):
    for j in range(4):
        img[i * c:(i + 1) * c, j * c:(j + 1) * c] = base * (0.88 + 0.16 * rng.random())
img *= (0.82 + 0.25 * noise(S, S, 30))[..., None]
dirt = noise(S, S, 80); img *= (1 - 0.25 * (dirt > 0.6)[..., None] * dirt[..., None])
for k in range(5):
    img[max(0, k * c - 2):k * c + 2, :] *= 0.55; img[:, max(0, k * c - 2):k * c + 2] *= 0.55
save("gach_hoa", img)
# tường vôi vàng cũ, ố mốc từ trên xuống + loang chân tường
n1 = noise(S, S, 100); n2 = noise(S, S, 8)
img = np.array((196, 182, 140)) * (0.8 + 0.18 * n1[..., None] + 0.06 * n2[..., None])
st = streaks(S, S, 14, 0.55)[..., None]
img = img * (1 - st) + np.array((70, 66, 48)) * st
mn = noise(S, S, 14)
mold = np.clip((mn - 0.68) * 3.0, 0, 1)[..., None] * 0.35
img = img * (1 - mold) + np.array((60, 64, 44)) * mold
save("tuong_cu", img)
# sơn xanh chân tường bong tróc
img = np.array((96, 140, 128)) * (0.85 + 0.2 * noise(S, S, 40)[..., None])
peel = (noise(S, S, 22) > 0.7)[..., None]
img = np.where(peel, np.array((196, 184, 150)) * (0.8 + 0.2 * n2[..., None]), img)
save("son_tuong", tile(img))
# bê tông ố
img = np.array((128, 126, 118)) * (0.75 + 0.3 * noise(S, S, 60)[..., None] + 0.08 * noise(S, S, 4)[..., None])
st = streaks(S, S, 20, 0.6)[..., None]
img = img * (1 - st) + np.array((50, 50, 46)) * st
save("be_tong", img)
# nền sân bê tông (không vệt chảy)
img = np.array((112, 110, 104)) * (0.72 + 0.3 * noise(S, S, 70)[..., None] + 0.1 * noise(S, S, 3)[..., None])
cr = np.zeros((S, S), np.uint8)
for _ in range(10):
    p = np.array([rng.integers(0, S), rng.integers(0, S)])
    for k in range(int(rng.integers(5, 14))):
        q = p + rng.integers(-30, 30, 2)
        cv2.line(cr, tuple(int(v) for v in p), tuple(int(v) for v in q), 255, 1, cv2.LINE_AA); p = q
img *= (1 - cr[..., None] / 255.0 * 0.5)
save("nen_san", tile(img))
# đá mài (terrazzo) cầu thang
img = np.zeros((S, S, 3), np.float32) + (150, 146, 136)
for _ in range(5000):
    p = (int(rng.integers(0, S)), int(rng.integers(0, S))); rr = int(rng.integers(1, 5))
    col = [(90, 86, 80), (210, 205, 195), (170, 130, 110), (60, 60, 60)][rng.integers(0, 4)]
    cv2.circle(img, p, rr, col, -1)
img *= (0.85 + 0.2 * noise(S, S, 50))[..., None]
save("da_mai", img, False)
# cửa cuốn tôn: gân ngang, gỉ sét
y = np.arange(S)[:, None]
rib = (np.sin(y / S * 2 * np.pi * 24) * 0.5 + 0.5) ** 2
img = np.array((120, 124, 120)) * (0.65 + 0.4 * rib[..., None]) * np.ones((S, S, 1))
rust = (noise(S, S, 30) > 0.66)[..., None] * noise(S, S, 6)[..., None]
img = img * (1 - rust) + np.array((120, 60, 30)) * rust
st = streaks(S, S, 12, 0.5)[..., None]
img = img * (1 - st) + np.array((60, 40, 30)) * st
save("cua_cuon", img)
# gỗ sơn xanh cửa (cửa căn hộ, cửa sổ chớp)
img = np.array((60, 110, 96)) * (0.8 + 0.25 * noise(S, S, 40)[..., None])
grain = np.sin(np.linspace(0, 60, S))[None, :] * 0.05
img *= (1 + grain[..., None])
peel = (noise(S, S, 18) > 0.74)[..., None]
img = np.where(peel, np.array((120, 80, 50)), img)
save("go_xanh", img)
# lịch bloc treo tường
img = np.zeros((360, 260, 3), np.uint8) + np.array((236, 230, 216), np.uint8)
img[:70] = (180, 40, 30)
cv2.putText(img, "23", (55, 250), cv2.FONT_HERSHEY_DUPLEX, 4.2, (170, 30, 25), 9, cv2.LINE_AA)
cv2.putText(img, "THANG 11", (60, 48), cv2.FONT_HERSHEY_DUPLEX, 1.0, (240, 220, 160), 2, cv2.LINE_AA)
cv2.putText(img, "1999", (90, 320), cv2.FONT_HERSHEY_DUPLEX, 1.1, (40, 40, 40), 2, cv2.LINE_AA)
save("lich", img, False)
# chăn hoa
img = np.zeros((S, S, 3), np.float32) + (150, 40, 50)
for _ in range(80):
    p = (int(rng.integers(0, S)), int(rng.integers(0, S)))
    cv2.circle(img, p, int(rng.integers(10, 26)), (220, 160, 70), -1)
    cv2.circle(img, p, 6, (240, 230, 200), -1)
save("chan_hoa", img)
print("ok")
