"""Makes the "A or B" jingle: my own words and tune, played by simple synths.

Run it with the Python that has Kokoro (an offline voice):
  %USERPROFILE%\\.videogen\\kokoro\\venv\\Scripts\\python.exe jingle.py
"""

import subprocess
import sys
import tempfile
from pathlib import Path

import numpy as np

RATE = 44100
BEAT = 60 / 120
BAR = BEAT * 4
HERE = Path(__file__).parent

# Each line starts on a bar and is squeezed to fit its beats.
WORDS = [
    (1, 0, 6.5, "am_puck", "Red hat, blue hat, growing by the tree!"),
    (3, 0, 6.5, "af_bella", "Somebody's dinner, or trouble for me?"),
    (5, 0, 6.5, "am_puck", "Sniff it, spin it, count to three!"),
    (7, 0, 3.4, "af_bella", "Make up your mind now..."),
    (8, 0, 1.0, "am_puck", "A!"),
    (8, 1, 0.9, "am_puck", "or"),
    (8, 2, 1.2, "af_bella", "B!"),
    (9, 0, 3.0, "am_puck", "Toxic, or tasty?"),
]

# The tune as (note, beats). 60 is middle C and None is a rest.
TUNE = [
    [(67, 1), (67, 0.5), (69, 0.5), (71, 1), (74, 1)],
    [(72, 1), (71, 0.5), (69, 0.5), (67, 2)],
    [(64, 1), (64, 0.5), (67, 0.5), (69, 1), (72, 1)],
    [(71, 1), (69, 0.5), (66, 0.5), (69, 2)],
    [(67, 0.5), (71, 0.5), (74, 1), (76, 0.5), (74, 0.5), (71, 1)],
    [(72, 0.5), (76, 0.5), (79, 1), (76, 1), (72, 1)],
    [(69, 1), (72, 1), (74, 1), (78, 1)],
    [(79, 1), (None, 1), (74, 1), (None, 1)],
]
# One chord for each bar: G, C, Em, D, G, C, D, G.
CHORDS = [(43, 47, 50), (48, 52, 55), (40, 43, 47), (50, 54, 57), (43, 47, 50), (48, 52, 55), (50, 54, 57), (43, 47, 50)]


def hertz(note):
    return 440 * 2 ** ((note - 69) / 12)


def mallet(note, seconds):
    """A wooden bar being hit, like a toy marimba."""
    t = np.arange(int(RATE * max(seconds, 0.5))) / RATE
    f = hertz(note)
    body = np.sin(2 * np.pi * f * t) * np.exp(-t * 6)
    knock = np.sin(2 * np.pi * f * 3.9 * t) * np.exp(-t * 26) * 0.35
    return (body + knock) * np.minimum(1, t * 900)


def bass(note, seconds):
    t = np.arange(int(RATE * seconds)) / RATE
    f = hertz(note)
    wave = np.sin(2 * np.pi * f * t) + 0.35 * np.sin(4 * np.pi * f * t) + 0.12 * np.sin(6 * np.pi * f * t)
    return wave * np.exp(-t * 3) * np.minimum(1, t * 400) * np.minimum(1, (seconds - t) * 60)


def noise(seconds, decay, seed):
    t = np.arange(int(RATE * seconds)) / RATE
    hiss = np.random.default_rng(seed).normal(0, 1, len(t))
    return np.diff(hiss, prepend=0) * np.exp(-t * decay)


def kick():
    t = np.arange(int(RATE * 0.28)) / RATE
    return np.sin(2 * np.pi * (48 * t + 9 * (1 - np.exp(-t * 32)))) * np.exp(-t * 11)


def put(track, sound, at, volume):
    start = int(at * RATE)
    end = min(len(track), start + len(sound))
    if end > start:
        track[start:end] += sound[: end - start] * volume


def music(bars, first_tune_bar, ending):
    track = np.zeros(int(RATE * bars * BAR))
    for bar in range(bars):
        start = bar * BAR
        chord = CHORDS[(bar - first_tune_bar) % 8]
        is_last = ending and bar == bars - 1
        if is_last:
            for note in (43, 67, 71, 74, 79):
                put(track, mallet(note, 1.6), start, 0.3)
            put(track, kick(), start, 0.8)
            continue
        put(track, bass(chord[0], BEAT * 1.4), start, 0.34)
        put(track, bass(chord[2] - 12, BEAT * 1.4), start + BEAT * 2, 0.3)
        for beat in range(4):
            put(track, kick(), start + beat * BEAT, 0.5 if beat % 2 == 0 else 0)
            put(track, noise(0.12, 38, 3), start + beat * BEAT, 0.13 if beat % 2 else 0)
            put(track, noise(0.04, 110, 4), start + (beat + 0.5) * BEAT, 0.07)
            for note in chord:
                put(track, mallet(note + 12, 0.25), start + (beat + 0.5) * BEAT, 0.07)
        if bar >= first_tune_bar:
            at = start
            for note, beats in TUNE[(bar - first_tune_bar) % 8]:
                if note:
                    put(track, mallet(note + 12, beats * BEAT), at, 0.2)
                at += beats * BEAT
    return track


def speak(kokoro, voice, text, beats):
    raw, _ = kokoro.create(text, voice=voice, speed=1.0, lang="en-us")
    raw = np.asarray(raw, np.float32)
    loud = np.flatnonzero(np.abs(raw) > 0.02)
    raw = raw[max(0, loud[0] - 300) : loud[-1] + 1200]
    # Never slower than natural, and never faster than 1.6 times.
    tempo = min(1.6, max(1.0, len(raw) / 24000 / (beats * BEAT)))
    with tempfile.TemporaryDirectory() as folder:
        source = Path(folder) / "in.f32"
        raw.tofile(source)
        result = subprocess.run(
            ["ffmpeg", "-v", "error", "-f", "f32le", "-ar", "24000", "-ac", "1", "-i", str(source)]
            + ["-af", f"atempo={tempo:.3f}", "-ar", str(RATE), "-f", "f32le", "-"],
            check=True,
            capture_output=True,
        )
    sound = np.frombuffer(result.stdout, np.float32)
    print(f"{text!r}: {len(sound) / RATE:.2f} s of {beats * BEAT:.2f}, tempo {tempo:.2f}")
    return sound / np.abs(sound).max()


def save(name, track):
    track = np.tanh(track * 1.1)
    track = (track / np.abs(track).max() * 0.89).astype(np.float32)
    subprocess.run(
        ["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(RATE), "-ac", "1", "-i", "-"]
        + ["-c:a", "libmp3lame", "-b:a", "160k", str(HERE / name)],
        input=track.tobytes(),
        check=True,
    )
    print(f"{name}: {len(track) / RATE:.1f} s")


def main():
    from kokoro_onnx import Kokoro

    models = Path.home() / ".videogen" / "kokoro" / "model"
    kokoro = Kokoro(str(models / "kokoro-v1.0.onnx"), str(models / "voices-v1.0.bin"))
    song = music(11, 1, ending=True)
    voices = np.zeros(len(song))
    for bar, beat, beats, voice, text in WORDS:
        put(voices, speak(kokoro, voice, text, beats), bar * BAR + beat * BEAT, 0.8)
    # The music dips while someone is speaking.
    level = np.convolve(np.abs(voices), np.ones(4410) / 4410, mode="same")
    song *= 1 - 0.5 * np.minimum(1, level * 8)
    save("a-or-b-jingle.mp3", song + voices)
    save("quiz-loop.mp3", music(8, 0, ending=False))


if __name__ == "__main__":
    sys.exit(main())
