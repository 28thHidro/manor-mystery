# Sóng biển vỗ kè (vòng lặp 32 s) + tiếng mòng biển kêu, tổng hợp bằng numpy
import numpy as np, subprocess, wave
from scipy.signal import butter, sosfilt
SR = 44100
rng = np.random.default_rng(5)
def lp(x, f, o=2): return sosfilt(butter(o, f, 'low', fs=SR, output='sos'), x)
def bp(x, a, b): return sosfilt(butter(2, [a, b], 'band', fs=SR, output='sos'), x)
def save(name, y):
    y = (np.clip(y, -1, 1) * 32767).astype(np.int16)
    tmp = f"/tmp/{name}.wav"
    with wave.open(tmp, "wb") as w:
        w.setnchannels(y.shape[1] if y.ndim > 1 else 1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(y.tobytes())
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp, "-c:a", "libvorbis", "-q:a", "4", f"assets/audio/{name}.ogg"], check=True)
# --- sóng ---
D = 32.0; n = int(SR * D); t = np.arange(n) / SR
out = np.zeros((n, 2))
for ch in range(2):
    noise = rng.normal(0, 1, n)
    rumble = lp(noise, 300) * 0.9
    hiss = bp(noise, 800, 5000) * 0.35
    env = np.zeros(n)
    tt = rng.uniform(0, 2)
    while tt < D:  # mỗi con sóng: dâng lên, vỡ, rút
        dur = rng.uniform(5.0, 8.0); amp = rng.uniform(0.6, 1.0)
        for k, tc in enumerate([tt, tt - D]):
            x = (t - tc) / dur
            env += amp * np.where((x > 0) & (x < 1), np.sin(np.pi * np.clip(x, 0, 1) ** 0.6) ** 2, 0)
        tt += dur * rng.uniform(0.7, 1.0)
    out[:, ch] = rumble * (0.35 + 0.65 * env) + hiss * env ** 2
out /= np.max(np.abs(out)) * 1.6
# nối vòng mượt: trộn đầu/cuối 1.5 s
f = int(SR * 1.5)
fade = np.linspace(0, 1, f)[:, None]
out[:f] = out[:f] * fade + out[-f:] * (1 - fade)
save("sea_waves", out[:-f])
# --- mòng biển ---
def call(dur, f0, f1):
    m = int(SR * dur); tt = np.arange(m) / SR
    fr = np.linspace(f0, f1, m) * (1 + 0.03 * np.sin(2 * np.pi * 28 * tt))
    ph = 2 * np.pi * np.cumsum(fr) / SR
    y = sum(np.sin(ph * k) / k ** 1.3 for k in range(1, 7))
    y += bp(rng.normal(0, 0.5, m), 1500, 4000)
    env = np.minimum(1, tt / 0.03) * np.exp(-tt / (dur * 0.6))
    return y * env
seq = []
for k in range(3):
    seq += [call(rng.uniform(0.22, 0.32), 1900, 1300) * (1 - k * 0.2), np.zeros(int(SR * rng.uniform(0.08, 0.16)))]
g = np.concatenate(seq); g = g / np.max(np.abs(g)) * 0.7
save("gull", g)
print("ok")
