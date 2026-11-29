"""Generate clean 16-bit 22050Hz mono WAV ambient & contextual foley SFX:
  - assets/audio/sfx/sfx_rain_ambience.wav  (3.0s seamless gentle rain pattering loop)
  - assets/audio/sfx/sfx_wash_spray.wav     (0.55s pressurized car-wash water spray)
  - assets/audio/sfx/sfx_wrench.wav         (0.28s metallic garage wrench ratchet clink)
  - assets/audio/sfx/sfx_door_chime.wav     (0.62s convenience-store "leng keng" bell chime)
"""

import math
import random
import struct
import wave
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SFX_DIR = ROOT / "assets" / "audio" / "sfx"
SR = 22050


def write_wav(path: Path, samples: list[float]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        frames = bytearray()
        for s in samples:
            clamped = max(-0.98, min(0.98, s))
            frames.extend(struct.pack("<h", int(clamped * 32767.0)))
        wf.writeframes(bytes(frames))


def make_rain_ambience() -> list[float]:
    rng = random.Random(42)
    dur = 3.0
    n = int(SR * dur)
    raw = [0.0] * n
    # Soft pink-ish filtered noise (Voss-like 3-pole smoothing)
    b0 = b1 = b2 = 0.0
    for i in range(n):
        w = rng.uniform(-1.0, 1.0)
        b0 = 0.992 * b0 + w * 0.065
        b1 = 0.960 * b1 + w * 0.095
        b2 = 0.820 * b2 + w * 0.090
        raw[i] = (b0 + b1 + b2) * 0.24

    # Sprinkle subtle tiny raindrop plinks
    for _ in range(38):
        pos = rng.randint(0, n - 600)
        freq = rng.uniform(1400.0, 2900.0)
        amp = rng.uniform(0.015, 0.038)
        for k in range(420):
            env = math.exp(-k / 95.0)
            raw[(pos + k) % n] += math.sin(2.0 * math.pi * freq * k / SR) * env * amp

    # Seamless crossfade last 0.25s with first 0.25s
    fade = int(SR * 0.25)
    for k in range(fade):
        t = k / float(fade)
        raw[k] = raw[k] * t + raw[n - fade + k] * (1.0 - t)
    return raw[: n - fade]


def make_wash_spray() -> list[float]:
    rng = random.Random(108)
    dur = 0.55
    n = int(SR * dur)
    out = [0.0] * n
    hp = 0.0
    lp = 0.0
    prev = 0.0
    for i in range(n):
        t = i / float(SR)
        w = rng.uniform(-1.0, 1.0)
        # Band-pass pressurized water hiss (~1.2kHz..5kHz)
        hp = 0.72 * (hp + w - prev)
        prev = w
        lp = 0.52 * lp + 0.48 * hp
        # Smooth nozzle sweep envelope
        env = min(1.0, t / 0.05) * math.exp(-max(0.0, t - 0.16) / 0.19)
        shimmer = 0.85 + 0.15 * math.sin(2.0 * math.pi * 16.0 * t)
        out[i] = lp * env * shimmer * 0.55
    return out


def make_wrench_clink() -> list[float]:
    rng = random.Random(77)
    dur = 0.28
    n = int(SR * dur)
    out = [0.0] * n
    hits = [(0.0, 1.0, 1.0), (0.11, 0.82, 1.14)]
    for start_t, gain, pitch in hits:
        s0 = int(start_t * SR)
        for i in range(s0, n):
            dt = (i - s0) / float(SR)
            if dt > 0.16:
                break
            env = math.exp(-dt / 0.028)
            click_n = rng.uniform(-1.0, 1.0) * math.exp(-dt / 0.004) * 0.35
            metal = (
                math.sin(2.0 * math.pi * 1480.0 * pitch * dt) * 0.48
                + math.sin(2.0 * math.pi * 2920.0 * pitch * dt) * 0.34
                + math.sin(2.0 * math.pi * 4260.0 * pitch * dt) * 0.20
            )
            out[i] += (metal * env + click_n) * gain * 0.52
    return out


def make_door_chime() -> list[float]:
    dur = 0.62
    n = int(SR * dur)
    out = [0.0] * n
    # Bright Vietnamese Mini-Mart two-tone "leng keng" (E6 -> C6)
    notes = [(0.0, 1318.5, 0.55), (0.14, 1046.5, 0.62)]
    for start_t, freq, gain in notes:
        s0 = int(start_t * SR)
        for i in range(s0, n):
            dt = (i - s0) / float(SR)
            atk = min(1.0, dt / 0.004)
            env = atk * math.exp(-dt / 0.15)
            tone = (
                math.sin(2.0 * math.pi * freq * dt) * 0.68
                + math.sin(2.0 * math.pi * freq * 2.0 * dt) * 0.24 * math.exp(-dt / 0.07)
                + math.sin(2.0 * math.pi * freq * 3.01 * dt) * 0.12 * math.exp(-dt / 0.04)
            )
            out[i] += tone * env * gain * 0.52
    return out


def main() -> None:
    write_wav(SFX_DIR / "sfx_rain_ambience.wav", make_rain_ambience())
    write_wav(SFX_DIR / "sfx_wash_spray.wav", make_wash_spray())
    write_wav(SFX_DIR / "sfx_wrench.wav", make_wrench_clink())
    write_wav(SFX_DIR / "sfx_door_chime.wav", make_door_chime())
    print("Generated 4 ambient & contextual foley WAV files successfully!")


if __name__ == "__main__":
    main()
