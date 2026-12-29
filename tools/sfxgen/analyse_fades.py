"""Looks for clicks in the recording made by render_fades.gd. Standard library only."""

import array
import struct
import sys

# The loudest mix of tones bends by about 0.0003 from sample to sample, a click by far more. The
# engine spreads each change of volume over a few milliseconds. That a fade is slow enough is
# the business of test_audio_music.gd.
TONES_END = 9.5
BEND_LIMIT = 0.001
# When each seam is played and what it is called, as in render_fades.gd.
SEAMS = {11.5: "music"} | {
    14.0 + index: name
    for index, name in enumerate(
        ("generator", "fire", "wind", "night", "interior", "sewer", "rain")
    )
}
# How far around the seam to look for the click, and how far for what is normal.
NEAR, FAR = 0.04, 0.4


def read_left(path: str) -> tuple[list[float], int]:
    """The left channel of the sound in an AVI file, and its sample rate."""
    data = open(path, "rb").read()
    # The format of the sound follows the second `strf`; the first is the picture's.
    second = data.index(b"strf", data.index(b"strf") + 4) + 8
    _, channels, rate, _, _, bits = struct.unpack("<HHIIHH", data[second : second + 16])
    sound = bytearray()
    place = data.index(b"movi") + 4
    while data[place : place + 4] in (b"00db", b"00dc", b"01wb"):
        size = struct.unpack("<I", data[place + 4 : place + 8])[0]
        if data[place : place + 4] == b"01wb":
            sound += data[place + 8 : place + 8 + size]
        place += 8 + size + size % 2
    samples = array.array({16: "h", 32: "i"}[bits], bytes(sound))
    full = float(1 << (bits - 1))
    return [value / full for value in samples[::channels]], rate


def bends(signal: list[float]) -> list[float]:
    return [abs(a - 2 * b + c) for a, b, c in zip(signal, signal[1:], signal[2:])]


def main() -> int:
    signal, rate = read_left(sys.argv[1])
    if len(signal) < (max(SEAMS) + FAR) * rate:
        print("ERROR: the recording is too short")
        return 1
    problems = []
    tones = signal[: round(TONES_END * rate)]
    if max(tones) < 0.1:
        problems.append("the tones are silent")
    tone_bends = bends(tones)
    worst = max(tone_bends)
    if worst > BEND_LIMIT:
        at = tone_bends.index(worst) / rate
        problems.append(f"click in a fade at {at:.2f} s, strength {worst:.4f}")
    for time, name in SEAMS.items():
        middle, near, far = round(time * rate), round(NEAR * rate), round(FAR * rate)
        window = bends(signal[middle - far : middle + far])
        at_seam = max(window[far - near : far + near])
        usual = max(window[: far - near] + window[far + near :])
        print(f"Seam of {name}: {at_seam:.4f}, elsewhere {usual:.4f}")
        if usual == 0.0:
            problems.append(f"{name} is silent")
        elif at_seam > usual * 1.5:
            problems.append(f"the loop of {name} clicks")
    for problem in problems:
        print(f"ERROR: {problem}")
    print(f"Fades: worst bend {worst:.5f} of {BEND_LIMIT} allowed, {len(problems)} problems")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
