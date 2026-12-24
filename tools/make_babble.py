# Tạo "giọng lầm rầm" cho từng nhân vật: âm tiết ngắn tổng hợp formant, không phải tiếng thật
import numpy as np, wave, os
from scipy.signal import lfilter
SR = 22050
OUT = "/home/claude/manor-mystery/assets/audio/babble"
VOW = {"a": (800, 1250, 2600), "e": (480, 1850, 2550), "i": (320, 2250, 3000), "o": (520, 900, 2450), "u": (360, 820, 2300), "ơ": (560, 1350, 2500)}
VOICES = {  # f0, hệ số formant, độ khàn, độ dài (s), số âm tiết
    "leon":   (122, 1.00, 0.05, 0.11),
    "martha": (188, 1.10, 0.06, 0.12),
    "lena":   (238, 1.18, 0.12, 0.10),
    "driver": (98,  0.92, 0.14, 0.12),
    "man":    (135, 1.00, 0.08, 0.11),
    "woman":  (205, 1.12, 0.07, 0.11),
}
def reson(x, f, bw):
    r = np.exp(-np.pi * bw / SR); th = 2 * np.pi * f / SR
    return lfilter([1 - r], [1, -2 * r * np.cos(th), r * r], x)
rng = np.random.default_rng(7)
for name, (f0, fs, breath, dur) in VOICES.items():
    for k, (vn, fm) in enumerate(VOW.items()):
        n = int(SR * dur * rng.uniform(0.85, 1.15))
        t = np.arange(n) / SR
        bend = rng.choice([-1, 1]) * rng.uniform(0.03, 0.12)
        f = f0 * (1 + bend * t / dur) * (1 + 0.01 * np.sin(2 * np.pi * 5.5 * t))
        ph = np.cumsum(f) / SR
        src = 2 * (ph % 1.0) - 1.0
        src = lfilter([1], [1, -0.85], src) * 0.25
        src += rng.normal(0, breath, n)
        y = sum(reson(src, F * fs, 80 + F * 0.06) * g for F, g in zip(fm, (1.0, 0.6, 0.25)))
        # phụ âm đầu: tiếng xì ngắn
        c = int(SR * 0.018)
        y[:c] += reson(rng.normal(0, 0.4, c), rng.uniform(2500, 4500), 1500) * np.linspace(1, 0, c)
        env = np.minimum(1, t / 0.008) * np.exp(-np.maximum(0, t - dur * 0.35) / (dur * 0.28))
        y = y * env
        y = y / (np.max(np.abs(y)) + 1e-6) * 0.6
        pcm = (y * 32767).astype(np.int16)
        with wave.open(os.path.join(OUT, f"{name}_{k}.wav"), "wb") as w:
            w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(pcm.tobytes())
print(len(os.listdir(OUT)), "files")
