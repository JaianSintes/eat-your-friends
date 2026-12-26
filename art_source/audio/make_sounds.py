"""Makes the sounds of the game that are drawn by code. The author chose each one (issue 196).

It needs numpy, and the Python of Blender has it:
    <blender>/5.3/python/bin/python.exe art_source/audio/make_sounds.py assets/audio/sfx
"""

import os
import sys
import wave

import numpy as np

RATE = 48000
# How loud a sound is, by its loudest third, and the highest peak.
LOUDNESS = 0.22
PEAK = 0.89
# Where the random numbers of each sound start, so that it always comes out the same.
INCREMENT = 261136684632268670825940853076396136793
STARTS = {
    "step": 208745520555909116978795849195383758904,
    "marinate": 128480423089897953855722835525658682794,
    "fuse_take": 108673599124876248053047490640388427648,
    "revealed": 118390857337611826536913973847785634550,
    "chef_inhale": 299523505520898524399171136008064470054,
    "ability_dash": 53311935061888528704898980999658474089,
}

rng = np.random.default_rng(0)


def times(seconds):
    return np.arange(int(seconds * RATE)) / RATE


def glide(points, seconds):
    """A pitch that moves. `points` are pairs of moment, from 0 to 1, and hertz."""
    x, y = zip(*points)
    return np.exp(np.interp(times(seconds), np.array(x) * seconds, np.log(y)))


def phase(hertz):
    return 2 * np.pi * np.cumsum(hertz) / RATE


def fade(sound, start, end):
    count, start, end = len(sound), int(start * RATE), int(end * RATE)
    gain = np.ones(count)
    gain[:start] = np.linspace(0, 1, start)
    gain[-end:] *= np.linspace(1, 0, end)
    return sound * gain


def decay(seconds, speed):
    return np.exp(-speed * times(seconds))


def noise(seconds):
    return rng.uniform(-1, 1, int(seconds * RATE))


def resonate(sound, hertz, width):
    """Leaves what is around a pitch, that can move."""
    size, hop = 1024, 256
    window = np.hanning(size)
    hertz = np.broadcast_to(hertz, len(sound))
    padded = np.concatenate([np.zeros(size), sound, np.zeros(size)])
    out = np.zeros(len(padded))
    bins = np.fft.rfftfreq(size, 1 / RATE)
    for at in range(0, len(padded) - size, hop):
        center = hertz[min(max(at + size // 2 - size, 0), len(sound) - 1)]
        gain = np.sqrt(1 + ((bins - center) / (width / 2)) ** 2)
        block = np.fft.rfft(padded[at : at + size] * window) / gain
        out[at : at + size] += np.fft.irfft(block, size) * window
    return out[size : size + len(sound)] / 1.5


def mix(*layers):
    """Each layer is its second, its sound and its volume."""
    out = np.zeros(max(int(at * RATE) + len(sound) for at, sound, _ in layers))
    for at, sound, volume in layers:
        start = int(at * RATE)
        out[start : start + len(sound)] += sound * volume
    return out


def whistle(points, seconds, vibrato, depth, air):
    hertz = glide(points, seconds) * (1 + depth * np.sin(2 * np.pi * vibrato * times(seconds)))
    angle = phase(hertz)
    tone = np.sin(angle) + 0.18 * np.sin(2 * angle) + 0.06 * np.sin(3 * angle)
    return fade(tone + air * resonate(noise(seconds), hertz, 500) * 4, 0.02, 0.05)


def boing(pitch, seconds, wobble, depth, speed, bend):
    fall = decay(seconds, speed)
    now = times(seconds)
    hertz = pitch * (1 + depth * fall * np.sin(2 * np.pi * wobble * now * (1 + 0.6 * now)))
    angle = phase(hertz * np.linspace(1, bend, int(seconds * RATE)))
    return fade(sum(np.sin(h * angle) / h**1.1 for h in range(1, 9)) * fall, 0.002, 0.03)


def pop(low, high, seconds):
    tone = np.sin(phase(glide([(0, low), (1, high)], seconds)))
    return fade(tone * decay(seconds, 25), 0.001, 0.01)


def drip(pitch, seconds):
    points = [(0, pitch), (0.25, pitch * 0.8), (1, pitch * 2.2)]
    return fade(np.sin(phase(glide(points, seconds))) * decay(seconds, 14), 0.002, 0.02)


def boil(seconds, rate, low, high):
    """Many drips, one over another."""
    out = np.zeros(int(seconds * RATE) + RATE)
    at = 0.0
    while at < seconds:
        length = rng.uniform(0.03, 0.1)
        sound = drip(np.exp(rng.uniform(np.log(low), np.log(high))), length)
        sound = sound * rng.uniform(0.3, 1)
        start = int(at * RATE)
        out[start : start + len(sound)] += sound
        at += rng.exponential(1 / rate)
    return fade(out[: int(seconds * RATE)], 0.005, 0.05)


def whoosh(points, seconds):
    swell = np.sin(np.pi * np.linspace(0, 1, int(seconds * RATE))) ** 0.8
    return fade(resonate(noise(seconds), glide(points, seconds), 900) * swell * 3, 0.01, 0.03)


def step():
    squeak = whistle([(0, 900), (1, 1500)], 0.05, 0, 0, 0.02)
    return mix((0, pop(180, 420, 0.06), 1), (0.015, squeak, 0.25))


def marinate():
    return boil(1.4, 34, 180, 900)


def fuse_take():
    return pop(320, 1700, 0.08)


def revealed():
    return boing(520, 0.5, 13, 0.55, 6, 1.4)


def chef_inhale():
    points = [(0, 1900), (0.5, 2500), (1, 3100)]
    air = whoosh([(0, 800), (1, 2200)], 2.0)
    return mix((0, air, 1), (0.2, whistle(points, 1.7, 5, 0.02, 0.02), 0.22))


def ability_dash():
    pull = boing(180, 0.25, 20, 0.2, 3, 1.6)
    spring = boing(330, 0.6, 13, 0.5, 5, 0.8)
    air = whoosh([(0, 900), (1, 3000)], 0.3)
    return mix((0, pull, 0.8), (0.2, spring, 1), (0.2, air, 0.6))


def save(path, sound):
    sound = sound - np.mean(sound)
    loudest = np.sort(sound**2)[-max(len(sound) // 3, 1) :]
    sound = np.tanh(sound * LOUDNESS / (np.sqrt(np.mean(loudest)) + 1e-9))
    sound *= min(1, PEAK / np.abs(sound).max())
    with wave.open(path, "wb") as file:
        file.setnchannels(1)
        file.setsampwidth(2)
        file.setframerate(RATE)
        file.writeframes((sound * 32767).astype("<i2").tobytes())


if __name__ == "__main__":
    for make in [step, marinate, fuse_take, revealed, chef_inhale, ability_dash]:
        state = rng.bit_generator.state
        state["state"] = {"state": STARTS[make.__name__], "inc": INCREMENT}
        rng.bit_generator.state = state
        save(os.path.join(sys.argv[1], f"sfx_{make.__name__}_01.wav"), make())
