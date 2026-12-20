"""Original procedural feel clips (stdlib only, no third-party samples).

knife_whoosh / knife_hit / dry_click / reload. Rebuild: python3 make_feel_audio.py
"""
import math, random, struct, wave
from pathlib import Path

R = 32000
rng = random.Random(20261220)


def write(name, samples):
    peak = max(1e-6, max(abs(s) for s in samples))
    gain = 0.82 / peak
    with wave.open(str(Path(__file__).with_name(name + ".wav")), "wb") as f:
        f.setparams((1, 2, R, len(samples), "NONE", "not compressed"))
        f.writeframes(b"".join(
            struct.pack("<h", round(32767 * max(-1.0, min(1.0, s * gain))))
            for s in samples))
    print(name, round(len(samples) / R, 3), "s peak", round(peak * gain, 3))


def noise(n):
    return [rng.uniform(-1, 1) for _ in range(n)]


def lowpass(x, alpha):
    out, y = [], 0.0
    for s in x:
        y += alpha * (s - y)
        out.append(y)
    return out


def highpass(x, alpha):
    out, y, prev = [], 0.0, 0.0
    for s in x:
        y = alpha * (y + s - prev)
        prev = s
        out.append(y)
    return out


def clack(dur, ring_hz, lp):
    """Short metallic mechanism clack: filtered noise burst + decaying ring."""
    n = round(dur * R)
    body = lowpass(noise(n), lp)
    return [body[i] * math.exp(-i / R * 90)
            + 0.45 * math.sin(2 * math.pi * ring_hz * i / R) * math.exp(-i / R * 140)
            for i in range(n)]


def place(buf, clip, at):
    start = round(at * R)
    for i, s in enumerate(clip):
        if start + i < len(buf):
            buf[start + i] += s


# Knife swing: band-swept noise, pitch falls as blade passes.
n = round(0.24 * R)
raw = noise(n)
lo, hi, whoosh = 0.0, 0.0, []
for i, s in enumerate(raw):
    t = i / n
    alpha = 0.55 - 0.42 * t          # sweep down
    lo += alpha * (s - lo)
    hi = 0.92 * (hi + lo - (whoosh[-1] if whoosh else 0.0))
    env = math.sin(math.pi * min(1.0, t * 1.15)) ** 1.6
    whoosh.append((lo - 0.35 * hi) * env)
write("knife_whoosh", whoosh)

# Knife hit: low thud + wet noise burst, no gore sample needed.
n = round(0.20 * R)
wet = lowpass(noise(n), 0.18)
hit = []
for i in range(n):
    t = i / R
    thud = math.sin(2 * math.pi * (95 - 260 * t) * t) * math.exp(-t * 26)
    squelch = wet[i] * math.exp(-t * 34) * (0.7 + 0.3 * math.sin(2 * math.pi * 47 * t))
    hit.append(0.85 * thud + 0.9 * squelch)
write("knife_hit", hit)

# Dry fire: striker click + faint spring ring.
buf = [0.0] * round(0.11 * R)
place(buf, clack(0.07, 2900, 0.65), 0.0)
place(buf, [s * 0.35 for s in clack(0.05, 3600, 0.7)], 0.038)
write("dry_click", buf)

# Reload: mag out / mag in / slide rack. 0.15s head so a dry click reads first.
buf = [0.0] * round(0.80 * R)
place(buf, clack(0.10, 1500, 0.35), 0.15)
place(buf, [s * 1.15 for s in clack(0.10, 950, 0.28)], 0.42)
place(buf, clack(0.08, 2100, 0.5), 0.62)
place(buf, [s * 0.9 for s in clack(0.09, 1700, 0.45)], 0.70)
write("reload", buf)
