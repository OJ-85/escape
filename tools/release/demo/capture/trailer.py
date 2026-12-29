#!/usr/bin/env python3
"""Cuts the filmed shots into the trailer, as trailer.json beside this file says.

    trailer.py <folder with the shots> <fonts> <out.mp4>

Steam takes H.264 with AAC, 1920 by 1080, 30 or 60 pictures a second, 5 Mbit a second or more.
"""

import json
import subprocess
import sys
import tempfile
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[4]
sys.path.insert(0, str(ROOT / "tools/release/demo"))
from store_art import BONE, logo  # noqa: E402

SIZE = (1920, 1080)
FPS = 30
FADE = 0.35


def caption(text: str, height: int, fonts: Path, path: Path) -> None:
    picture = Image.new("RGBA", SIZE, (0, 0, 0, 0))
    font = ImageFont.truetype(str(fonts / "barlow_condensed_semibold.ttf"), 84)
    at = (SIZE[0] // 2, height)
    glow = Image.new("RGBA", SIZE, (0, 0, 0, 0))
    ImageDraw.Draw(glow).text(at, text, font=font, fill=(0, 0, 0, 255), anchor="mm", stroke_width=14)
    picture.alpha_composite(glow.filter(ImageFilter.GaussianBlur(12)))
    ImageDraw.Draw(picture).text(at, text, font=font, fill=BONE, anchor="mm")
    picture.save(path)


def title(fonts: Path, path: Path) -> None:
    picture = Image.new("RGB", SIZE, (4, 4, 6))
    mark = logo(900, fonts, False)
    picture.paste(mark, ((SIZE[0] - 900) // 2, (SIZE[1] - mark.height) // 2), mark)
    picture.save(path)


def ffmpeg(*arguments: str) -> None:
    subprocess.run(["ffmpeg", "-v", "error", "-y", *arguments], check=True)


def main() -> None:
    shots, fonts, out = (Path(argument) for argument in sys.argv[1:4])
    plan = json.loads((Path(__file__).parent / "trailer.json").read_text())
    codec = ["-r", str(FPS), "-c:v", "libx264", "-pix_fmt", "yuv420p", "-c:a", "aac", "-ar", "48000", "-ac", "2"]
    # The parts are encoded again at the end, so they are made large and fast.
    rough = ["-preset", "veryfast", "-crf", "10"]
    with tempfile.TemporaryDirectory() as folder:
        work = Path(folder)
        parts = []
        for number, clip in enumerate(plan["clips"]):
            length = clip["seconds"]
            inputs = ["-ss", str(clip["start"]), "-t", str(length), "-i", str(shots / f"{clip['shot']}.mp4")]
            chain = f"[0:v]fade=in:st=0:d={FADE},fade=out:st={length - FADE}:d={FADE}[cut]"
            last = "[cut]"
            if "text" in clip:
                caption(clip["text"], clip.get("text_height", 180), fonts, work / f"{number}.png")
                inputs += ["-loop", "1", "-t", str(length), "-i", str(work / f"{number}.png")]
                chain += (
                    f";[1:v]fps={FPS},fade=in:st=0.3:d=0.4:alpha=1,fade=out:st={length - 0.9}:d=0.4:alpha=1[text]"
                    ";[cut][text]overlay[done]"
                )
                last = "[done]"
            chain += f";[0:a]afade=in:d=0.15,afade=out:st={length - 0.3}:d=0.3[sound]"
            part = work / f"part_{number:02}.mp4"
            ffmpeg(*inputs, "-filter_complex", chain, "-map", last, "-map", "[sound]", "-t", str(length), *codec, *rough, str(part))
            parts.append(part)
        title(fonts, work / "title.png")
        length = plan["title_seconds"]
        part = work / "title.mp4"
        ffmpeg(
            "-loop", "1", "-t", str(length), "-i", str(work / "title.png"), "-f", "lavfi", "-t", str(length),
            "-i", "anullsrc=r=48000:cl=stereo", "-vf", f"fade=in:d=0.8,fade=out:st={length - 1}:d=1", *codec, *rough, str(part),
        )
        parts.append(part)
        (work / "list.txt").write_text("".join(f"file '{part}'\n" for part in parts))

        inputs, chains, names = [], [], ["[game]"]
        for number, piece in enumerate(plan["music"], 1):
            length = piece["to"] - piece["from"]
            inputs += ["-stream_loop", "-1", "-t", str(length), "-i", str(ROOT / piece["file"])]
            chains.append(
                f"[{number}:a]afade=in:d=1.5,afade=out:st={length - 2}:d=2,volume={piece['volume']},"
                f"adelay={round(piece['from'] * 1000)}:all=1[m{number}]"
            )
            names.append(f"[m{number}]")
        chains.insert(0, "[0:a]volume=0.8[game]")
        mix = f"{''.join(names)}amix=inputs={len(names)}:normalize=0:duration=first,loudnorm=I=-16:TP=-1.5[sound]"
        ffmpeg(
            "-f", "concat", "-safe", "0", "-i", str(work / "list.txt"), *inputs, "-filter_complex", ";".join([*chains, mix]),
            "-map", "0:v", "-map", "[sound]", *codec, "-b:v", "12M", "-minrate", "8M", "-maxrate", "16M",
            "-bufsize", "24M", "-preset", "medium", "-b:a", "192k", "-movflags", "+faststart", str(out),
        )


if __name__ == "__main__":
    main()
