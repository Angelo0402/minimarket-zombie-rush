"""Bloque 6 Feel/Sonido — 100% original procedural audio (numpy, stdlib wav).
No samples, no third-party audio. Regenerates:
  audio/night_ambient_loop.wav  (32 s stereo, seamless loop master)
  audio/dog_alarm.wav           (4.2 s stereo one-shot, dog rounds 5/10/15)
  audio/boss_sting.wav          (4.5 s stereo one-shot, boss round 11)
Encode the loop for the game with:
  ffmpeg -i night_ambient_loop.wav -c:a libvorbis -q:a 4 night_ambient_loop.ogg
"""
import wave
from pathlib import Path

import numpy as np

SR = 44100
OUT = Path(__file__).resolve().parent.parent / "audio"
rng = np.random.default_rng(20261220)


def write_wav(name: str, stereo: np.ndarray) -> None:
    peak = float(np.max(np.abs(stereo))) or 1.0
    print(f"{name}: {len(stereo)/SR:.2f}s peak={20*np.log10(peak):.1f} dBFS "
          f"rms={20*np.log10(np.sqrt(np.mean(stereo**2))):.1f} dBFS")
    pcm = np.clip(stereo, -1, 1)
    with wave.open(str(OUT / name), "wb") as f:
        f.setparams((2, 2, SR, len(pcm), "NONE", "not compressed"))
        f.writeframes((pcm * 32767).astype("<i2").tobytes())


def lowpass(x: np.ndarray, cutoff_hz: float) -> np.ndarray:
    a = 1.0 - np.exp(-2 * np.pi * cutoff_hz / SR)
    y = np.empty_like(x)
    acc = 0.0
    for i, v in enumerate(x):  # one-pole, fine at these lengths
        acc += a * (v - acc)
        y[i] = acc
    return y


def tone(freq, t, harmonics=(1.0, 0.35, 0.12)):
    """freq may be scalar or per-sample array (glide)."""
    phase = 2 * np.pi * np.cumsum(np.broadcast_to(freq, t.shape)) / SR
    return sum(amp * np.sin(phase * (i + 1)) for i, amp in enumerate(harmonics))


# ---------------------------------------------------------------- ambient loop
def ambient_loop() -> np.ndarray:
    dur = 32.0
    n = int(dur * SR)
    t = np.arange(n) / SR
    L = np.zeros(n)
    R = np.zeros(n)

    # Pad: Dm - Bb - Gm - A7sus, 8 s each, raised-cosine windows that wrap
    # around the loop point so bar 4 melts back into bar 1 (seamless).
    chords = [  # (root, [chord tones Hz])
        (73.42, [146.83, 174.61, 220.00, 293.66]),   # Dm
        (58.27, [116.54, 146.83, 174.61, 233.08]),   # Bb
        (49.00, [98.00, 146.83, 196.00, 246.94]),    # Gm
        (55.00, [110.00, 164.81, 220.00, 261.63]),   # A sus
    ]
    def q(f):  # quantize to whole cycles over the loop -> phase-continuous seam
        return round(f * dur) / dur

    for bar, (root, notes) in enumerate(chords):
        # circular distance to this bar's centre -> periodic envelope
        centre = bar * 8.0 + 4.0
        dist = np.abs(((t - centre + dur / 2) % dur) - dur / 2)
        env = np.clip(1.0 - dist / 8.0, 0, 1) ** 1.5
        env = env * env * (3 - 2 * env)  # smoothstep
        sub = 0.16 * np.sin(2 * np.pi * q(root) * t) * env
        L += sub
        R += sub
        for i, f in enumerate(notes):
            f = q(f)
            detune = q(f * (1.0 + (0.0016 if i % 2 else -0.0016))) / f
            voice = (np.sin(2 * np.pi * f * t)
                     + 0.6 * np.sin(2 * np.pi * f * detune * t)
                     + 0.18 * np.sin(2 * np.pi * f * 2 * t)) / 1.78
            # slow stereo drift, periodic over the loop
            pan = 0.5 + 0.35 * np.sin(2 * np.pi * (t / dur) + i * 1.7)
            L += 0.055 * voice * env * np.sqrt(1 - pan)
            R += 0.055 * voice * env * np.sqrt(pan)

    # Sparse music-box plucks (D minor pentatonic), tails wrapped to loop start.
    plucks = [(1.5, 587.33), (5.0, 440.00), (9.5, 523.25), (13.0, 349.23),
              (17.5, 440.00), (21.0, 659.25), (25.5, 523.25), (29.0, 392.00)]
    tail = int(3.0 * SR)
    tt = np.arange(tail) / SR
    for start, f in plucks:
        note = (np.sin(2 * np.pi * f * tt) + 0.35 * np.sin(2 * np.pi * f * 2.99 * tt)
                + 0.12 * np.sin(2 * np.pi * f * 5.01 * tt)) * np.exp(-tt * 1.6)
        note *= np.minimum(1, tt * 300)
        idx = (int(start * SR) + np.arange(tail)) % n
        pan = 0.3 + 0.4 * ((start * 7) % 1)
        np.add.at(L, idx, 0.10 * note * np.sqrt(1 - pan))
        np.add.at(R, idx, 0.10 * note * np.sqrt(pan))

    # Wind: filtered noise, gain LFO periodic over the loop; ends crossfaded
    # into the start so the noise itself has no seam.
    # FFT-filtered noise is exactly periodic over n samples -> no seam.
    spectrum = np.fft.rfft(rng.standard_normal(n))
    freqs = np.fft.rfftfreq(n, 1 / SR)
    spectrum *= 1.0 / (1.0 + (freqs / 420.0) ** 2)
    wind = np.fft.irfft(spectrum, n)
    wind = wind / (np.max(np.abs(wind)) or 1)
    gust = 0.55 + 0.45 * np.sin(2 * np.pi * 2 * t / dur - 1.2)
    L += 0.028 * wind * gust
    R += 0.024 * np.roll(wind, SR // 3) * gust

    # Minimarket neon/fridge hum, barely there, slow tremolo (periodic).
    hum = (0.006 * np.sin(2 * np.pi * 120 * t) + 0.003 * np.sin(2 * np.pi * 240 * t))
    hum *= 0.7 + 0.3 * np.sin(2 * np.pi * 4 * t / dur)
    L += hum
    R += hum

    out = np.stack([L, R], axis=1)
    out *= 0.42 / np.max(np.abs(out))  # peak ~ -7.5 dBFS; player sits at -14 dB
    return out


# ------------------------------------------------------------------ dog alarm
def howl(dur: float, f0: float, f_peak: float, f1: float) -> np.ndarray:
    t = np.arange(int(dur * SR)) / SR
    shape = np.sin(np.pi * np.clip(t / dur, 0, 1)) ** 0.7
    freq = f0 + (f_peak - f0) * np.sin(np.pi * np.clip(t / dur, 0, 1) * 0.85)
    freq = freq + (f1 - freq) * np.clip((t / dur - 0.75) / 0.25, 0, 1)
    freq *= 1 + 0.012 * np.sin(2 * np.pi * 5.5 * t) * shape  # vibrato
    voice = tone(freq, t, (1.0, 0.42, 0.16, 0.05))
    breath = lowpass(rng.standard_normal(len(t)), 1600)
    breath /= np.max(np.abs(breath)) or 1
    return (voice + 0.10 * breath) * shape


def dog_alarm() -> np.ndarray:
    dur = 4.2
    n = int(dur * SR)
    t = np.arange(n) / SR
    L = np.zeros(n)
    R = np.zeros(n)

    def place(sig, start, gain, pan):
        i = int(start * SR)
        seg = sig[:max(0, n - i)]
        L[i:i + len(seg)] += gain * seg * np.sqrt(1 - pan)
        R[i:i + len(seg)] += gain * seg * np.sqrt(pan)

    # Grave alarm pulse under everything: two slow foghorn swells (G2 + D3
    # fifth, slight detune beating) — reads "dog round" before the howls.
    for start in (0.0, 1.9):
        seg_t = np.arange(int(1.8 * SR)) / SR
        env = np.sin(np.pi * seg_t / 1.8) ** 1.4
        horn = (np.sin(2 * np.pi * 98.0 * seg_t)
                + 0.7 * np.sin(2 * np.pi * 98.7 * seg_t)
                + 0.45 * np.sin(2 * np.pi * 146.83 * seg_t)) / 2.15
        place(horn * env, start, 0.34, 0.5)

    # Three howls answering each other across the street.
    place(howl(1.9, 520, 880, 470), 0.15, 0.42, 0.30)
    place(howl(1.6, 610, 990, 540), 1.35, 0.34, 0.72)
    place(howl(1.5, 470, 760, 420), 2.45, 0.30, 0.45)

    # Close growl-bark tail: short distorted low bursts, last one bigger.
    for start, gain in ((3.35, 0.30), (3.62, 0.34), (3.92, 0.44)):
        seg_t = np.arange(int(0.24 * SR)) / SR
        freq = 150 - 70 * (seg_t / 0.24)
        bark = np.tanh(2.2 * tone(freq, seg_t, (1.0, 0.6, 0.35)))
        bark *= np.exp(-seg_t * 16) * np.minimum(1, seg_t * 400)
        place(bark, start, gain, 0.5)

    out = np.stack([L, R], axis=1)
    # gentle fade-out, no click
    fade = int(0.25 * SR)
    out[-fade:] *= np.linspace(1, 0, fade)[:, None]
    out *= 0.80 / np.max(np.abs(out))
    return out


# ----------------------------------------------------------------- boss sting
def boss_sting() -> np.ndarray:
    dur = 4.5
    n = int(dur * SR)
    t = np.arange(n) / SR
    L = np.zeros(n)
    R = np.zeros(n)

    def place(sig, start, gain, pan=0.5):
        i = int(start * SR)
        seg = sig[:max(0, n - i)]
        L[i:i + len(seg)] += gain * seg * np.sqrt(1 - pan)
        R[i:i + len(seg)] += gain * seg * np.sqrt(pan)

    # Impact: sub drop 92 -> 36 Hz + noise thump, at 0 / 0.55 / 1.15 s.
    for start, gain in ((0.0, 0.95), (0.55, 0.75), (1.15, 1.0)):
        seg_t = np.arange(int(1.1 * SR)) / SR
        freq = 36 + 56 * np.exp(-seg_t * 7)
        sub = np.sin(2 * np.pi * np.cumsum(freq) / SR) * np.exp(-seg_t * 3.2)
        thump = lowpass(rng.standard_normal(len(seg_t)), 240)
        thump /= np.max(np.abs(thump)) or 1
        place(sub + 0.5 * thump * np.exp(-seg_t * 22), start, gain)

    # Dissonant brass cluster (D3 Eb3 A3 — semitone + tritone), saw-ish,
    # lowpassed, swelling in after the first hit and holding under heartbeat.
    seg_t = np.arange(int(3.6 * SR)) / SR
    env = np.minimum(1, seg_t * 2.2) * np.exp(-np.maximum(0, seg_t - 1.6) * 0.55)
    for f, pan in ((146.83, 0.35), (155.56, 0.65), (220.00, 0.5), (293.66, 0.5)):
        saw = sum(np.sin(2 * np.pi * f * k * seg_t) / k for k in range(1, 9))
        place(lowpass(saw, 1100) * env, 0.35, 0.16, pan)

    # High string screech gliding down into the cluster.
    seg_t = np.arange(int(1.4 * SR)) / SR
    freq = 1560 * np.exp(-seg_t * 1.1)
    screech = tone(freq, seg_t, (1.0, 0.3)) * np.sin(np.pi * seg_t / 1.4) ** 1.5
    place(screech, 0.05, 0.10, 0.5)

    # Heartbeat after the hits: two double-thumps, then silence for the roar.
    for start in (2.3, 3.15):
        for off, gain in ((0.0, 0.55), (0.22, 0.38)):
            seg_t = np.arange(int(0.35 * SR)) / SR
            freq = 44 + 26 * np.exp(-seg_t * 18)
            beat = np.sin(2 * np.pi * np.cumsum(freq) / SR) * np.exp(-seg_t * 11)
            place(beat, start + off, gain)

    out = np.stack([L, R], axis=1)
    fade = int(0.4 * SR)
    out[-fade:] *= np.linspace(1, 0, fade)[:, None]
    out *= 0.85 / np.max(np.abs(out))
    return out


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    loop = ambient_loop()
    write_wav("night_ambient_loop.wav", loop)
    # Seam check: boundary step vs typical sample step inside the loop.
    step = np.abs(np.diff(loop, axis=0))
    seam = np.abs(loop[0] - loop[-1])
    print(f"loop seam step={seam.max():.5f}  p99.9 inner step="
          f"{np.percentile(step, 99.9):.5f}  max inner step={step.max():.5f}")
    write_wav("dog_alarm.wav", dog_alarm())
    write_wav("boss_sting.wav", boss_sting())
