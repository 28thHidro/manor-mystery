"""Texture vẽ tay cho nhà ba gian Bắc Bộ (tự sinh, CC0)."""
import numpy as np, cv2, os
OUT = "assets/textures/vn"
rng = np.random.default_rng(7)
def noise(h, w, s, oct=4):
    a = np.zeros((h, w), np.float32)
    for o in range(oct):
        k = max(2, int(s / 2 ** o))
        n = rng.random((h // k + 2, w // k + 2)).astype(np.float32)
        a += cv2.resize(n, (w + 2 * k, h + 2 * k), interpolation=cv2.INTER_CUBIC)[k:k + h, k:k + w] / 2 ** o
    a -= a.min(); return a / a.max()
def tile(img):  # làm liền mép bằng trộn với bản dịch nửa
    h, w = img.shape[:2]
    sh = np.roll(np.roll(img, h // 2, 0), w // 2, 1)
    y = np.abs(np.linspace(-1, 1, h))[:, None]; x = np.abs(np.linspace(-1, 1, w))[None, :]
    m = np.clip(np.maximum(x, y) * 1.6 - 0.6, 0, 1)[..., None]
    return (img * (1 - m) + sh * m)
def paint(img):
    img = np.clip(img, 0, 255).astype(np.uint8)
    for _ in range(2): img = cv2.bilateralFilter(img, 7, 40, 5)
    return img
def save(n, img): cv2.imwrite(f"{OUT}/{n}.png", cv2.cvtColor(paint(img), cv2.COLOR_RGB2BGR))
S = 512
# gỗ lim: nâu đỏ sẫm, vân dọc
def wood(base, dark, name, stretch=30):
    y = np.linspace(0, 1, S)[:, None]; n = noise(S, S, 64)
    v = np.sin((np.linspace(0, 1, S)[None, :] * 70 + n * 2.5) * np.pi) * 0.5 + 0.5
    g = cv2.resize(noise(S // stretch + 2, S, 8), (S, S))
    t = (0.35 + v * 0.18 + g * 0.3 + noise(S, S, 8) * 0.17)[..., None]
    img = np.array(dark) * (1 - t) + np.array(base) * t
    save(name, tile(img))
wood((122, 62, 38), (52, 24, 16), "lim")
wood((150, 96, 56), (80, 48, 28), "go_sang")
# sơn son (đỏ son) + then (đen) có vân nứt
n = noise(S, S, 48)[..., None]
save("son", tile(np.array((150, 30, 22)) * (0.75 + 0.35 * n)))
save("then", tile(np.array((34, 20, 16)) * (0.8 + 0.4 * n)))
# gạch Bát Tràng 30cm: 512px = 1.2m -> 4x4 viên
img = np.zeros((S, S, 3), np.float32); c = S // 4
for i in range(4):
    for j in range(4):
        col = np.array((168, 82, 52)) * (0.85 + 0.25 * rng.random()) + rng.normal(0, 6, 3)
        img[i * c:(i + 1) * c, j * c:(j + 1) * c] = col
img *= (0.8 + 0.3 * noise(S, S, 24))[..., None]
for k in range(5):
    img[max(0, k * c - 3):k * c + 3, :] = (150, 140, 120); img[:, max(0, k * c - 3):k * c + 3] = (150, 140, 120)
save("gach", img)
# tường vôi vàng đất, có loang ẩm phía dưới
n1 = noise(S, S, 96); n2 = noise(S, S, 10)
img = np.array((196, 182, 150)) * (0.82 + 0.15 * n1[..., None] + 0.06 * n2[..., None])
save("voi", tile(img))
# gạch trần (tường hồi) đỏ sẫm
img = np.zeros((S, S, 3), np.float32); bh = S // 8
for r in range(8):
    off = (r % 2) * (S // 8)
    for b in range(-1, 5):
        x0 = b * S // 4 + off
        col = np.array((140, 66, 44)) * (0.8 + 0.3 * rng.random())
        img[r * bh:(r + 1) * bh, max(0, x0):max(0, x0 + S // 4)] = col
    img[r * bh:r * bh + 5] = (170, 160, 140)
for r in range(8):
    off = (r % 2) * (S // 8)
    for b in range(5):
        x = b * S // 4 + off
        if 0 <= x < S: img[r * bh:(r + 1) * bh, max(0, x - 2):x + 3] = (170, 160, 140)
img *= (0.85 + 0.25 * noise(S, S, 16))[..., None]
save("gach_tuong", img)
# ngói ta (mặt dưới nhìn từ trong: lớp ngói + mè)
img = np.zeros((S, S, 3), np.float32)
for r in range(16):
    for col in range(8):
        c0 = np.array((150, 74, 48)) * (0.75 + 0.3 * rng.random())
        img[r * 32:(r + 1) * 32, col * 64:(col + 1) * 64] = c0
        img[r * 32 + 26:(r + 1) * 32, col * 64:(col + 1) * 64] *= 0.55
img *= (0.8 + 0.3 * noise(S, S, 20))[..., None]
save("ngoi", img)
# chiếu cói: đan sợi, viền đỏ
y, x = np.mgrid[0:S, 0:S]
weave = ((x // 6 + y // 24) % 2) * 0.12 + np.sin(x * 1.05) * 0.06
img = np.array((206, 178, 112)) * (0.85 + weave[..., None] + 0.1 * noise(S, S, 8)[..., None])
for k in (40, 52, 460, 472): img[k:k + 6] = (150, 40, 32)
save("chieu", img)
# câu đối / hoành phi: nền son, chữ vàng (nét bút trừu tượng)
def board(w, h, name, chars, vertical):
    img = np.zeros((h, w, 3), np.float32) + np.array((40, 22, 16))
    img[8:-8, 8:-8] = (140, 28, 20)
    img[8:-8, 8:-8] *= (0.85 + 0.25 * noise(h - 16, w - 16, 30))[..., None]
    img[14:-14, 14:-14][:6] = (200, 160, 70)
    cv2.rectangle(img, (14, 14), (w - 15, h - 15), (200, 160, 70), 3)
    for i in range(chars):
        if vertical: cx, cy, s = w // 2, int(h * (i + 0.5) / chars), w * 0.32
        else: cx, cy, s = int(w * (i + 0.5) / chars), h // 2, h * 0.3
        r2 = np.random.default_rng(i * 13 + len(name))
        for _ in range(6):
            p = (int(cx + r2.uniform(-s, s)), int(cy + r2.uniform(-s, s)))
            q = (int(cx + r2.uniform(-s, s)), int(cy + r2.uniform(-s, s)))
            cv2.line(img, p, q, (226, 186, 90), max(3, int(s * 0.16)), cv2.LINE_AA)
    cv2.imwrite(f"{OUT}/{name}.png", cv2.cvtColor(np.clip(img, 0, 255).astype(np.uint8), cv2.COLOR_RGB2BGR))
board(1024, 256, "hoanh_phi", 4, False)
board(128, 1024, "cau_doi", 7, True)
# ảnh thờ đen trắng (bóng người mờ, không phải người thật)
img = np.zeros((320, 240), np.float32) + 70
cv2.ellipse(img, (120, 120), (52, 66), 0, 0, 360, 170, -1)
cv2.ellipse(img, (120, 300), (100, 90), 0, 180, 360, 120, -1)
img = cv2.GaussianBlur(img, (0, 0), 6) + noise(320, 240, 6) * 30
img = np.dstack([img * 1.0, img * 0.95, img * 0.82])
cv2.imwrite(f"{OUT}/anh_tho.png", cv2.cvtColor(np.clip(img, 0, 255).astype(np.uint8), cv2.COLOR_RGB2BGR))
# tranh Đông Hồ đơn giản: nền giấy dó vàng, hình con gà cách điệu (khối màu)
img = np.zeros((400, 300, 3), np.float32) + np.array((230, 210, 160))
img *= (0.9 + 0.1 * noise(400, 300, 8))[..., None]
cv2.ellipse(img, (150, 220), (90, 70), 0, 0, 360, (170, 40, 30), -1)
cv2.circle(img, (210, 140), 34, (170, 40, 30), -1)
cv2.ellipse(img, (70, 170), (40, 70), -30, 0, 360, (40, 90, 60), -1)
cv2.ellipse(img, (150, 230), (55, 35), 0, 0, 360, (220, 170, 60), -1)
for k in range(4): cv2.line(img, (130 + k * 18, 285), (125 + k * 18, 330), (40, 30, 20), 5)
cv2.rectangle(img, (6, 6), (293, 393), (40, 30, 20), 4)
cv2.imwrite(f"{OUT}/dong_ho.png", cv2.cvtColor(np.clip(img, 0, 255).astype(np.uint8), cv2.COLOR_RGB2BGR))
print("ok")
