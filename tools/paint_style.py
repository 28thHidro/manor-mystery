"""Biến texture ảnh chụp thành kiểu vẽ tay (gần Identity V): làm phẳng chi tiết nhỏ,
giữ đường nét lớn, tăng nhẹ độ bão hoà, ngả ấm.
Dùng: python3 tools/paint_style.py <ảnh vào> [<ảnh ra>]  (không có ảnh ra = ghi đè)"""
import sys, cv2, numpy as np

def painterly(img, strength=1.0):
    """Làm mềm chi tiết vụn (vân ảnh chụp) nhưng giữ đường nét lớn → cảm giác tô màu bằng cọ."""
    h, w = img.shape[:2]
    p = cv2.resize(img, (max(64, w // 2), max(64, h // 2)), interpolation=cv2.INTER_AREA)
    for _ in range(int(2 * strength) + 1):
        p = cv2.bilateralFilter(p, 9, 35, 6)
    p = cv2.resize(p, (w, h), interpolation=cv2.INTER_CUBIC).astype(np.float32)
    # gom màu nhẹ (như các mảng màu cọ)
    p = np.round(p / 10.0) * 10.0 * 0.5 + p * 0.5
    hsv = cv2.cvtColor(np.clip(p, 0, 255).astype(np.uint8), cv2.COLOR_BGR2HSV).astype(np.float32)
    hsv[..., 1] = np.clip(hsv[..., 1] * 1.1, 0, 255)
    p = cv2.cvtColor(hsv.astype(np.uint8), cv2.COLOR_HSV2BGR).astype(np.float32)
    p = p * np.array([0.97, 1.0, 1.04])
    noise = cv2.GaussianBlur(np.random.default_rng(7).normal(0, 1, (h, w)).astype(np.float32), (0, 0), 5)
    p *= (1 + 0.04 * noise / (noise.std() + 1e-6))[..., None]
    return np.clip(p, 0, 255).astype(np.uint8)

if __name__ == "__main__":
    src = sys.argv[1]; dst = sys.argv[2] if len(sys.argv) > 2 else src
    img = cv2.imread(src, cv2.IMREAD_COLOR)
    cv2.imwrite(dst, painterly(img))
