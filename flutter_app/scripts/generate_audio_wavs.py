"""Generate local WAV clips matching web `src/shared/splatik/audio.ts` tone recipes."""

from __future__ import annotations

import math
import struct
import wave
from pathlib import Path

OUT = Path(__file__).resolve().parents[1] / "assets" / "audio"
SR = 22050


def write_wav(path: Path, samples: list[float]) -> None:
    with wave.open(str(path), "w") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        frames = b"".join(
            struct.pack(
                "<h",
                max(-32767, min(32767, int(s * 32767))),
            )
            for s in samples
        )
        w.writeframes(frames)


def tone(
    freq: float,
    dur: float,
    wave_type: str = "sine",
    gain: float = 0.25,
    slide_to: float | None = None,
) -> list[float]:
    n = int(SR * dur)
    samples: list[float] = []
    for i in range(n):
        t = i / SR
        env = math.exp(-3.5 * t / max(dur, 1e-6))
        if slide_to is not None and dur > 0 and freq > 0 and slide_to > 0:
            frac = t / dur
            f = freq * ((slide_to / freq) ** frac)
        else:
            f = freq
        phase = 2 * math.pi * f * t
        if wave_type == "triangle":
            p = (phase / (2 * math.pi)) % 1.0
            s = -(2 * abs(2 * p - 1) - 1)
        elif wave_type == "square":
            s = 1.0 if math.sin(phase) >= 0 else -1.0
        elif wave_type == "sawtooth":
            p = (phase / (2 * math.pi)) % 1.0
            s = 2 * p - 1
        else:
            s = math.sin(phase)
        samples.append(s * gain * env)
    return samples


def concat(*parts: list[float], gap: float = 0.0) -> list[float]:
    out: list[float] = []
    for i, part in enumerate(parts):
        out.extend(part)
        if i < len(parts) - 1 and gap > 0:
            out.extend([0.0] * int(SR * gap))
    return out


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    write_wav(OUT / "click.wav", tone(660, 0.08, "triangle", 0.25, 880))
    write_wav(
        OUT / "confirm.wav",
        concat(tone(523, 0.1, "triangle", 0.25), tone(784, 0.14, "triangle", 0.25), gap=0.07),
    )
    write_wav(OUT / "shoot.wav", tone(420, 0.07, "square", 0.05, 220))
    write_wav(OUT / "splat.wav", tone(180, 0.12, "sawtooth", 0.08, 70))
    write_wav(OUT / "lob.wav", tone(300, 0.25, "triangle", 0.15, 700))
    write_wav(OUT / "roll.wav", tone(200, 0.18, "triangle", 0.12, 420))
    write_wav(OUT / "refill.wav", tone(500, 0.3, "sine", 0.12, 900))
    write_wav(
        OUT / "tag.wav",
        concat(tone(784, 0.1, "square", 0.1), tone(1047, 0.18, "square", 0.1), gap=0.08),
    )
    write_wav(OUT / "countdown.wav", tone(659, 0.12, "square", 0.12))
    write_wav(OUT / "countdown_go.wav", tone(988, 0.3, "square", 0.12))
    write_wav(
        OUT / "win.wav",
        concat(
            tone(523, 0.25, "triangle", 0.25),
            tone(659, 0.25, "triangle", 0.25),
            tone(784, 0.25, "triangle", 0.25),
            tone(1047, 0.25, "triangle", 0.25),
            gap=0.12,
        ),
    )
    write_wav(OUT / "hurt.wav", tone(220, 0.1, "sawtooth", 0.07, 90))

    scale = [392, 440, 523, 587, 659, 784, 880]
    pattern = [0, 2, 4, 2, 5, 4, 2, 1, 0, 2, 4, 6, 5, 4, 2, 4]
    music: list[float] = []
    step_n = int(SR * 0.24)
    for step, idx in enumerate(pattern):
        note = tone(scale[idx], 0.35, "sine", 0.16)
        if step % 4 == 0:
            bass = tone(scale[idx] / 2, 0.5, "triangle", 0.12)
            mixed = []
            for i in range(max(len(note), len(bass))):
                a = note[i] if i < len(note) else 0.0
                b = bass[i] if i < len(bass) else 0.0
                mixed.append(max(-1.0, min(1.0, a + b)))
            if len(mixed) < step_n:
                mixed.extend([0.0] * (step_n - len(mixed)))
            music.extend(mixed[:step_n])
        else:
            chunk = note[:step_n] if len(note) >= step_n else note + [0.0] * (step_n - len(note))
            music.extend(chunk)
    write_wav(OUT / "music_loop.wav", music)
    files = sorted(p.name for p in OUT.glob("*.wav"))
    print("generated", files)
    print("bytes", sum((OUT / f).stat().st_size for f in files))


if __name__ == "__main__":
    main()
