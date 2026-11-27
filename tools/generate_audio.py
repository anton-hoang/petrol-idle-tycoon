#!/usr/bin/env python3
"""
Procedural Chiptune SFX & BGM Generator for Gas Empire: Idle Tycoon.
Generates royalty-free 16-bit mono 22050Hz WAV files under assets/audio/.
"""
import math
import random
import struct
import wave
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
AUDIO_DIR = ROOT / "assets/audio"
SAMPLE_RATE = 22050


def save_wav(rel_path: str, samples: list[float]) -> None:
    out = AUDIO_DIR / rel_path
    out.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(out), "w") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SAMPLE_RATE)
        frames = bytearray()
        for s in samples:
            clamped = max(-1.0, min(1.0, s))
            frames.extend(struct.pack("<h", int(clamped * 32767)))
        wf.writeframes(bytes(frames))


def square(phase: float, duty: float = 0.5) -> float:
    return 1.0 if (phase % 1.0) < duty else -1.0


def triangle(phase: float) -> float:
    p = phase % 1.0
    return 4.0 * p - 1.0 if p < 0.5 else 3.0 - 4.0 * p


def synth_notes(notes: list[tuple[float, float, str, float]]) -> list[float]:
    """notes: list of (freq_hz, duration_sec, wave_type, volume)"""
    out: list[float] = []
    phase = 0.0
    for freq, dur, wtype, vol in notes:
        n = int(SAMPLE_RATE * dur)
        for i in range(n):
            t = i / max(1, n)
            env = min(1.0, t * 18.0) * (1.0 - t * 0.7)
            if freq <= 0.0:
                val = 0.0
            else:
                phase += freq / SAMPLE_RATE
                if wtype == "square":
                    val = square(phase, 0.25)
                elif wtype == "tri":
                    val = triangle(phase)
                elif wtype == "noise":
                    val = random.uniform(-1.0, 1.0)
                else:
                    val = math.sin(phase * 2.0 * math.pi)
            out.append(val * vol * env)
    return out


def generate_sfx() -> None:
    # Coin ting (B5 -> E6)
    save_wav("sfx/sfx_coin.wav", synth_notes([
        (987.77, 0.06, "square", 0.32),
        (1318.51, 0.14, "square", 0.30),
    ]))
    # Pump pulse
    save_wav("sfx/sfx_pump.wav", synth_notes([
        (220.0, 0.05, "tri", 0.30),
        (280.0, 0.06, "tri", 0.28),
        (240.0, 0.05, "noise", 0.12),
    ]))
    # Upgrade fanfare (C5 E5 G5 C6)
    save_wav("sfx/sfx_upgrade.wav", synth_notes([
        (523.25, 0.06, "square", 0.28),
        (659.25, 0.06, "square", 0.28),
        (783.99, 0.06, "square", 0.30),
        (1046.50, 0.16, "square", 0.32),
    ]))
    # Car horn beep-beep
    save_wav("sfx/sfx_horn.wav", synth_notes([
        (440.0, 0.08, "square", 0.24),
        (0.0, 0.05, "square", 0.0),
        (466.16, 0.11, "square", 0.26),
    ]))
    # Event alert chime
    save_wav("sfx/sfx_event.wav", synth_notes([
        (660.0, 0.09, "square", 0.28),
        (880.0, 0.09, "square", 0.28),
        (660.0, 0.09, "square", 0.28),
        (990.0, 0.16, "square", 0.30),
    ]))
    # UI click
    save_wav("sfx/sfx_click.wav", synth_notes([
        (720.0, 0.03, "square", 0.22),
    ]))
    # Angry customer
    save_wav("sfx/sfx_angry.wav", synth_notes([
        (310.0, 0.08, "square", 0.25),
        (230.0, 0.14, "square", 0.25),
    ]))
    # Prestige victory fanfare
    save_wav("sfx/sfx_prestige.wav", synth_notes([
        (523.25, 0.08, "square", 0.30),
        (659.25, 0.08, "square", 0.30),
        (783.99, 0.08, "square", 0.30),
        (1046.50, 0.12, "square", 0.32),
        (1318.51, 0.28, "square", 0.34),
    ]))


def generate_bgm() -> None:
    """Cozy upbeat 8-bar village chiptune loop (C major pentatonic, ~10.6s seamless loop)."""
    bpm = 135.0
    step_sec = 60.0 / bpm / 2.0  # 8th note
    melody_hz = [
        523.25, 659.25, 783.99, 659.25, 880.00, 783.99, 659.25, 587.33,
        523.25, 587.33, 659.25, 783.99, 659.25, 0.0,    587.33, 0.0,
        523.25, 659.25, 783.99, 1046.5, 880.00, 783.99, 659.25, 587.33,
        659.25, 587.33, 523.25, 440.00, 523.25, 0.0,    392.00, 0.0,
    ]
    bass_hz = [
        130.81, 0.0, 196.00, 0.0, 174.61, 0.0, 196.00, 0.0,
        130.81, 0.0, 164.81, 0.0, 146.83, 0.0, 196.00, 0.0,
        130.81, 0.0, 196.00, 0.0, 174.61, 0.0, 164.81, 0.0,
        146.83, 0.0, 196.00, 0.0, 130.81, 0.0, 130.81, 0.0,
    ]
    samples_per_step = int(SAMPLE_RATE * step_sec)
    out: list[float] = []
    m_phase = 0.0
    b_phase = 0.0
    for m_freq, b_freq in zip(melody_hz, bass_hz):
        for i in range(samples_per_step):
            t = i / max(1, samples_per_step)
            m_env = min(1.0, t * 14.0) * (1.0 - t * 0.45)
            b_env = min(1.0, t * 10.0) * (1.0 - t * 0.55)
            m_val = 0.0
            b_val = 0.0
            if m_freq > 0.0:
                m_phase += m_freq / SAMPLE_RATE
                m_val = square(m_phase, 0.25) * 0.14 * m_env
            if b_freq > 0.0:
                b_phase += b_freq / SAMPLE_RATE
                b_val = triangle(b_phase) * 0.20 * b_env
            out.append(m_val + b_val)
    save_wav("music/bgm_stage1.wav", out)


def main() -> None:
    random.seed(42)
    generate_sfx()
    generate_bgm()
    print("[OK] Generated 8 chiptune SFX and 1 looping chiptune BGM WAV.")


if __name__ == "__main__":
    main()
