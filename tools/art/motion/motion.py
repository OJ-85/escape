#!/usr/bin/env python3
"""Photograph a clip under a moving lamp and audit every transition on that rig."""

import argparse
import html
import json
import math
import os
import subprocess
import tempfile
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

from measure import audit, bindings

ROOT = Path(__file__).resolve().parents[3]
SCENE = "res://game/art/sandbox/motion.tscn"
INK = "#191e21"
PAPER = "#efe9db"
ACCENT = "#e7bb67"
JOINTS = {"hand_l": "#ffaf72", "hand_r": "#ff6060", "foot_l": "#80d9f6",
          "foot_r": "#50b2ad", "head": "#f8e394"}


def capture(rig: str, clip: str, folder: Path) -> dict:
    command = ["xvfb-run", "-a", os.environ.get("GODOT", str(ROOT / ".tools/godot/godot")),
               "--path", str(ROOT), "--audio-driver", "Dummy", "--rendering-driver", "opengl3",
               "--resolution", "384x384", "--fixed-fps", "60", SCENE, "--",
               "--rig=" + rig, "--clip=" + clip, "--motion-out=" + str(folder)]
    with tempfile.TemporaryDirectory() as home:
        env = dict(os.environ, XDG_DATA_HOME=home, LIBGL_ALWAYS_SOFTWARE="1")
        run = subprocess.run(command, env=env, stdout=subprocess.PIPE,
                             stderr=subprocess.STDOUT, text=True, timeout=300)
    (folder / "capture.log").write_text(run.stdout)
    if run.returncode or "Motion captured" not in run.stdout or "ERROR:" in run.stdout:
        raise ValueError(f"Capture failed, see {folder / 'capture.log'}")
    return json.loads((folder / "samples.json").read_text())


def strip(frames: list[Image.Image], label: str, clip: dict, folder: Path) -> None:
    cols = min(len(frames), 8)
    width = max(im.width for im in frames)
    height = max(im.height for im in frames)
    step = max(120, width + 20)
    row = height + 86
    board = Image.new("RGB", (max(460, step * cols + 20), row * math.ceil(len(frames)/cols) + 56), INK)
    pen = ImageDraw.Draw(board)
    pen.text((16, 13), label, PAPER, ImageFont.load_default(size=20))
    strike = round(clip["strike"] * (len(frames) - 1)) if clip["strike"] else -1
    outlines = Image.new("RGB", (45 * cols, 45 * math.ceil(len(frames) / cols)), PAPER)
    for i, frame in enumerate(frames):
        x, y = 10 + i % cols * step, 46 + i // cols * row
        pen.rectangle((x, y, x + step - 3, y + row - 3), "#373b3a")
        if i == strike:
            pen.rectangle((x, y, x + step - 3, y + row - 3), outline=ACCENT, width=3)
        pen.text((x+7, y+5), f"{i+1:02d}" + ("   STRIKE" if i == strike else ""), ACCENT)
        board.paste(frame, (x + (step - width)//2, y + 23), frame)
        mask = frame.getchannel("A")
        mask = mask.resize(tuple(max(1, round(45 * n / max(frame.size))) for n in frame.size),
                           Image.Resampling.LANCZOS)
        tile = Image.new("RGB", (45,45), PAPER)
        tile.paste("black", ((45-mask.width)//2,(45-mask.height)//2), mask.point(lambda v: 255 if v>80 else 0))
        outlines.paste(tile, (i%cols*45,i//cols*45))
        board.paste(tile, (x+(step-45)//2,y+height+31))
    board.save(folder / "strip.png")
    outlines.save(folder / "silhouettes.png")


def paths(poses: list, ppm: float, base: Image.Image, folder: Path) -> None:
    board = Image.new("RGB", (768, 816), INK)
    ghost = base.resize((768, 768))
    board.paste(ghost, (0, 0), ghost.getchannel("A").point(lambda x: round(x*0.46)))
    pen = ImageDraw.Draw(board)
    for i, (name, colour) in enumerate(JOINTS.items()):
        pts = [(384+p[name][0]*2*ppm,384+p[name][1]*2*ppm) for p in poses if name in p]
        if not pts:
            continue
        pen.line(pts, fill=colour, width=3)
        for j, (x, y) in enumerate(pts):
            r = 6 if j == 0 else 2
            pen.ellipse((x-r,y-r,x+r,y+r),fill=colour)
        pen.text((20+i*148,774), name.replace("_"," "), colour, ImageFont.load_default(size=20))
    board.save(folder / "paths.png")


def films(frames: list[Image.Image], seconds: float, folder: Path) -> None:
    for rate, name in [(1,"full"),(0.25,"quarter")]:
        # Feed the exact same camera samples at the two rates. No interpolated pictures.
        count = max(1, round(60 * seconds / rate))
        command = ["ffmpeg","-v","error","-f","rawvideo","-pix_fmt","rgb24","-s","384x384",
                   "-r","60","-i","-","-an","-c:v","libx264","-crf","15","-pix_fmt","yuv420p",
                   "-movflags","+faststart",str(folder / (name+".mp4"))]
        with subprocess.Popen(command, stdin=subprocess.PIPE) as run:
            for i in range(count):
                frame = frames[min(len(frames)-1, int(i*len(frames)/count))]
                bg = Image.new("RGB",frame.size,"#373b3a")
                bg.paste(frame,(0,0),frame)
                run.stdin.write(bg.tobytes())
        if run.returncode:
            raise RuntimeError(f"ffmpeg failed for {name}")


def page(folder: Path, label: str, report: dict) -> None:
    lines = []
    for name, row in report["clips"].items():
        values = [row["slide_m"], row["seam_excess_m"], row["strike_error_s"]]
        cells = "".join("<td>—</td>" if n is None else f"<td>{n*scale:.1f}</td>"
                        for n, scale in zip(values, [100,100,1000]))
        cuts = ", ".join(f"{html.escape(k)} ({v['end_m']*100:.1f})" for k,v in row["to"].items() if v["pop"])
        lines.append(f"<tr><th>{html.escape(name)}</th>{cells}<td>{row['samples_per_s']:.1f}</td>"
                     f"<td>{', '.join(row['flags'])}</td><td>{cuts}</td></tr>")
    links = " · ".join(f"{a} → {b}" for a,b in report["borrowed"].items())
    (folder / "index.html").write_text(f"""<!doctype html><meta charset="utf-8">
<title>{html.escape(label)}</title><style>
body{{margin:3vw auto;background:{INK};color:{PAPER};font:16px/1.5 system-ui;max-width:1320px}}
img{{width:100%}}video,.paths{{width:32%;vertical-align:middle}}th,td{{border-bottom:1px solid #495355;padding:8px;text-align:left}}
h1,th{{color:{ACCENT}}}table{{border-collapse:collapse;font-variant-numeric:tabular-nums}}
</style><h1>{html.escape(label)}</h1><img alt="All samples and silhouettes" src="strip.png">
<h2>Normal speed · Quarter speed · Joint paths</h2>
<video muted loop controls autoplay src="full.mp4"></video>
<video muted loop controls autoplay src="quarter.mp4"></video>
<img class="paths" alt="Joint paths, with large dots at the start" src="paths.png">
<h2>Rig audit</h2><p>{html.escape(links)}</p>
<p>Positive seam excess is a larger step on wrapping. Negative strike error means early contact.
Cuts compare the last pose to the next start before blending. See measures.json for every pair and interrupted cut.</p>
<table><tr><th>Clip</th><th>Slide cm</th><th>Seam excess cm</th><th>Strike ms</th><th>Hz</th>
<th>Flags</th><th>Cuts over 6 cm (cm)</th></tr>{''.join(lines)}</table>""")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("rig")
    parser.add_argument("clip")
    parser.add_argument("folder", type=Path)
    args = parser.parse_args()
    folder = args.folder.resolve()
    folder.mkdir(parents=True, exist_ok=True)
    if any(folder.iterdir()):
        parser.error("choose an empty directory")
    (folder / ".gdignore").touch()
    borrowed = bindings(ROOT, args.rig)
    actual = borrowed.get(args.clip, args.clip)
    data = capture(args.rig, actual, folder)
    clips = data["clips"]
    clip = clips[actual]
    report = audit(clips, borrowed)
    report.update(rig=args.rig, requested=args.clip, shown=actual)
    (folder / "measures.json").write_text(json.dumps(report,indent=2)+"\n")
    label = f"{args.rig}   /   {args.clip}" + (f"   via {actual}" if actual != args.clip else "")
    frames = []
    for i in range(len(clip["poses"])):
        with Image.open(folder / f"{i:04d}.png") as im:
            frames.append(im.convert("RGBA"))
    masks = [im.getbbox() for im in frames]
    if not all(masks):
        raise ValueError("empty silhouette")
    box = tuple(f(v) for f,v in zip((min,min,max,max),zip(*masks)))
    strip([im.crop(box) for im in frames], label, clip, folder)
    paths(clip["poses"],data["pixels_per_metre"],frames[0],folder)
    films(frames,clip["seconds"],folder)
    page(folder,label,report)
    print(label, report["clips"][actual]["flags"], folder / "index.html")


if __name__ == "__main__":
    main()
