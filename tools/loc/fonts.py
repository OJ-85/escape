#!/usr/bin/env python3
"""Gives every translation the letters that the game's own fonts do not have.

  pip install -r tools/loc/requirements.txt
  python3 tools/loc/fonts.py

A font for Chinese has 17 MB. So only the letters that a translation uses are kept, and this has
to run again after each import. Which font stands in for which language is in fonts.json.
"""

import io
import json
import shutil
import sys
import urllib.parse
import urllib.request
from functools import cache
from pathlib import Path

from fontTools import subset
from fontTools.ttLib import TTFont
from fontTools.varLib import instancer
from loc_texts import ROOT, TEXT, languages, translation, write_rows

FOLDER = ROOT / "assets/licensed/loc"
MANIFEST = ROOT / "assets/manifest/loc.json"
LEDGER = ROOT / "assets/ledger/loc.csv"
CACHE = ROOT / "build/loc/fonts"
PLAN = json.loads((ROOT / "tools/loc/fonts.json").read_text(encoding="utf-8"))
# Barlow has these, including Vietnamese. What lies beyond needs a font of its own.
OWN_LETTERS = ((0x20, 0x24F), (0x1E00, 0x1EFF), (0x2010, 0x2026), (0x20AC, 0x20AC))


# Lines stay as high as with Barlow. Noto would make them a quarter higher, for signs above and
# below the letters that no language here uses.
ASCENT, DESCENT = 1.0, 0.2


def set_line_height(font: TTFont) -> None:
    ascent, descent = (round(part * font["head"].unitsPerEm) for part in (ASCENT, DESCENT))
    font["hhea"].ascent, font["hhea"].descent, font["hhea"].lineGap = ascent, -descent, 0
    table = font["OS/2"]
    table.sTypoAscender, table.sTypoDescender, table.sTypoLineGap = ascent, -descent, 0
    table.usWinAscent, table.usWinDescent = ascent, descent


def letters_of(text: str) -> set[int]:
    codes = {ord(letter) for letter in text if letter.isprintable()}
    return {code for code in codes if not any(low <= code <= high for low, high in OWN_LETTERS)}


@cache
def original(file: str) -> bytes:
    path = CACHE / Path(file).name
    if not path.exists():
        path.parent.mkdir(parents=True, exist_ok=True)
        (CACHE.parent / ".gdignore").touch()
        with urllib.request.urlopen(PLAN["source"] + urllib.parse.quote(file)) as answer:
            path.write_bytes(answer.read())
    return path.read_bytes()


def write_font(want: dict, letters: set[int], path: Path) -> dict[str, str]:
    """Writes the part of a font that is needed, and tells its name and author."""
    font = TTFont(io.BytesIO(original(want["file"])))
    lacking = letters - set(font.getBestCmap())
    if lacking:
        shown = " ".join(f"{chr(code)} (U+{code:04X})" for code in sorted(lacking)[:12])
        print(f"Note: {Path(want['file']).name} has no {shown}")
    # First the letters, because setting the weight of 30,000 of them takes a minute.
    options = subset.Options(layout_features=["kern", "liga", "locl", "mark", "mkmk", "ccmp"])
    cutter = subset.Subsetter(options)
    cutter.populate(unicodes=letters)
    cutter.subset(font)
    if "weight" in want:
        font = instancer.instantiateVariableFont(font, {"wght": want["weight"]})
    set_line_height(font)
    path.parent.mkdir(parents=True, exist_ok=True)
    font.save(path)
    names = TTFont(io.BytesIO(original(want["file"])))["name"]
    return {"name": names.getDebugName(1), "author": names.getDebugName(0)}


def entry(name: str, kind: str, path: Path) -> dict[str, str]:
    where = path.relative_to(ROOT).as_posix()
    return {"id": name, "type": kind, "path": where, "origin": "licensed", "licence": "OFL-1.1"}


def write_language(locale: str, manifest: list, ledger: dict) -> None:
    about = TEXT / locale / "language.json"
    facts = json.loads(about.read_text(encoding="utf-8"))
    texts = [row[locale] for rows in translation(locale).values() for row in rows.values()]
    letters = letters_of("".join(texts))
    facts.pop("fonts", None)
    if letters:
        plan = next((each for each in PLAN["sets"] if locale in each["languages"]), None)
        if plan is None:
            sys.exit(f"tools/loc/fonts.json names no font for {locale}")
        made = {}
        for role in PLAN["roles"]:
            if role in plan:
                path = FOLDER / f"{locale.lower()}_{role}.ttf"
                ledger[plan[role]["file"]] = write_font(plan[role], letters, path)
                made[role] = f"font.loc.{locale.lower()}.{role}"
                manifest.append(entry(made[role], "font", path))
                print(f"{path.name}: {len(letters)} letters, {path.stat().st_size // 1024} KB")
        stands_in = {"heading": "strong", "hand": "body"}
        facts["fonts"] = {
            own: list(dict.fromkeys([made.get(role) or made[stands_in[role]], made["body"]]))
            for role, own in PLAN["roles"].items()
        }
    about.write_text(json.dumps(facts, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


def write_names(manifest: list, ledger: dict) -> None:
    """In the list of languages each is called by its own name, whichever is in use."""
    made = 0
    for plan in PLAN["sets"]:
        names = ""
        for locale in set(languages()) & set(plan["languages"]):
            about = json.loads((TEXT / locale / "language.json").read_text(encoding="utf-8"))
            names += about["name"]
        if letters := letters_of(names):
            made += 1
            path = FOLDER / f"names_{made}.ttf"
            ledger[plan["body"]["file"]] = write_font(plan["body"], letters, path)
            manifest.append(entry(f"font.loc.names.n{made}", "font", path))


def main() -> int:
    manifest: list[dict[str, str]] = []
    ledger: dict[str, dict[str, str]] = {}
    if FOLDER.exists():
        shutil.rmtree(FOLDER)
    for locale in languages():
        write_language(locale, manifest, ledger)
    write_names(manifest, ledger)
    if not manifest:
        MANIFEST.unlink(missing_ok=True)
        LEDGER.unlink(missing_ok=True)
        print("No translation needs a font of its own.")
        return 0
    licence = FOLDER / "OFL.txt"
    authors = "\n".join(sorted({each["author"] for each in ledger.values()}))
    terms = (ROOT / "assets/licensed/ui/OFL.txt").read_text(encoding="utf-8").split("\n", 1)[1]
    licence.write_text(f"{authors}\n{terms}", encoding="utf-8")
    manifest.append(entry("other.loc.licence", "other", licence))
    lines = ",\n".join(f"  {json.dumps(each)}" for each in manifest)
    MANIFEST.write_text(f"[\n{lines}\n]\n", encoding="utf-8")
    sources = [
        {
            "path": "assets/licensed/loc", "name": each["name"], "author": each["author"],
            "source": f"https://github.com/google/fonts/tree/main/ofl/{file.split('/')[0]}",
            "licence": "OFL-1.1",
        }
        for file, each in sorted(ledger.items())
    ]
    write_rows(LEDGER, ["path", "name", "author", "source", "licence"], sources)
    return 0


if __name__ == "__main__":
    sys.exit(main())
