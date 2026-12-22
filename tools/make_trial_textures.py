"""Texture cho tầng trệt mẫu (theo ảnh Identity V): sàn đá kem lát ô lớn có điểm hình thoi
đá đen ở góc, tường sơn kem mịn. Chạy: python3 tools/make_trial_textures.py"""
import cv2, numpy as np, os, sys
sys.path.insert(0, os.path.dirname(__file__))
from paint_style import painterly
T = os.path.join(os.path.dirname(__file__), '..', 'assets', 'textures') + '/'
M = '/tmp/acgm/'
N = 1024                     # = 1.6 m (2 x 2 viên đá 0.8 m)
cream = cv2.resize(cv2.imread(M + 'Marble012/Marble012_1K-JPG_Color.jpg'), (N, N)).astype(np.float32)
cream = cream * np.array([0.93, 0.97, 1.0])            # BGR → ngả kem
dark = cv2.resize(cv2.imread(M + 'Marble006/Marble006_1K-JPG_Color.jpg'), (N, N)).astype(np.float32) * 1.15
img = cream.copy()
tile = N // 2
mask = np.zeros((N, N), np.uint8)
for cy in range(0, N + 1, tile):
    for cx in range(0, N + 1, tile):
        d = 70
        pts = np.array([[cx, cy - d], [cx + d, cy], [cx, cy + d], [cx - d, cy]], np.int32)
        cv2.fillPoly(mask, [pts], 255, cv2.LINE_AA)
m = (mask.astype(np.float32) / 255)[..., None]
img = img * (1 - m) + dark * m
# viền kim loại mảnh quanh hình thoi + mạch vữa
edge = cv2.morphologyEx(mask, cv2.MORPH_GRADIENT, np.ones((3, 3), np.uint8)).astype(np.float32)[..., None] / 255
img = img * (1 - edge) + np.array([90, 150, 190]) * edge
for k in range(0, N + 1, tile):
    cv2.line(img, (k, 0), (k, N), (120, 135, 150), 3, cv2.LINE_AA)
    cv2.line(img, (0, k), (N, k), (120, 135, 150), 3, cv2.LINE_AA)
img = painterly(np.clip(img, 0, 255).astype(np.uint8), 0.5)
cv2.imwrite(T + 'trial_floor_albedo.jpg', img)
# tường sơn kem: nền vữa mịn, loang rất nhẹ
p = cv2.resize(cv2.imread('/home/claude/manor-mystery/assets/textures/acg/Plaster004_color.jpg'), (512, 512)).astype(np.float32)
p = (p - p.mean()) * 0.25 + np.array([196, 210, 220])     # BGR kem ấm
cv2.imwrite(T + 'trial_wall_albedo.jpg', painterly(np.clip(p, 0, 255).astype(np.uint8), 0.5))
# gỗ tối cho cột, dầm, khung
w = cv2.resize(cv2.imread('/home/claude/manor-mystery/assets/textures/acg/Wood049_color.jpg'), (512, 512)).astype(np.float32)
w = w * np.array([0.42, 0.5, 0.62])
cv2.imwrite(T + 'trial_wood_albedo.jpg', painterly(np.clip(w, 0, 255).astype(np.uint8), 0.6))
print('ok')
