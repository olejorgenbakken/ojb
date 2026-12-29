#!/usr/bin/env python3
"""Draws the App Store pictures with the game's own renderer, and paints each headline on the road.

    swift build -c release --product Preview
    pip install fonttools mapbox-earcut numpy pillow
    ios/store/pictures/make.py .build/release/Preview build/store/pictures [1320 2868]

All but REBUILD are seen from the camera of the game. The words are the only thing the game does not have.
"""

import math
import subprocess
import sys
import tempfile
from pathlib import Path

import mapbox_earcut
import numpy as np
from fontTools.pens.recordingPen import DecomposingRecordingPen
from fontTools.ttLib import TTFont
from PIL import Image

FONT = TTFont(Path(__file__).parent / "../../../Sources/Klippe/Fonts/DelaGothicOne-Regular.ttf")
INK = "#2C2440"
# As in Palette.swift, to hide the line in the middle of the road between the letters. Wet stone is darker.
ROAD = {"canyon": "#FBF1E2", "roofs": "#FBF1E2", "forest": "#F6F0DC", "peaks": "#FFF6E2", "desert": "#FFF3DA"}
WET = "#DDD4C7"


def linear(colour):
    parts = [int(colour[i : i + 2], 16) / 255 for i in (1, 3, 5)]
    return [c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in parts]


def outlines(letter):
    """The closed lines of a letter, with a capital one high, and how wide it is."""
    name, scale = FONT.getBestCmap()[ord(letter)], 1 / FONT["OS/2"].sCapHeight
    pen = DecomposingRecordingPen(FONT.getGlyphSet())
    FONT.getGlyphSet()[name].draw(pen)
    lines = []
    for step, points in pen.value:
        if step == "moveTo":
            lines.append([points[0]])
        elif points:
            bend = [np.array(p, float) for p in (lines[-1][-1], *points)]
            for t in [1] if len(bend) == 2 else np.linspace(0, 1, 13)[1:]:
                at = bend
                while len(at) > 1:
                    at = [a + (b - a) * t for a, b in zip(at, at[1:])]
                lines[-1].append(tuple(at[0]))
    return [np.array(line) * scale for line in lines], FONT["hmtx"][name][0] * scale


def area(line):
    x, y = line.T
    return (x @ np.roll(y, -1) - y @ np.roll(x, -1)) / 2


def flat(word):
    """The triangles of a word, one high, and how wide it is."""
    triangles, across = [], 0
    for letter in word:
        lines, wide = outlines(letter)
        outer = max(lines, key=lambda line: abs(area(line)))
        # No capital here has more than one part, so all other lines are holes.
        lines = [outer] + [line for line in lines if line is not outer]
        points = np.concatenate(lines).astype(np.float32)
        ends = np.cumsum([len(line) for line in lines]).astype(np.uint32)
        for triangle in mapbox_earcut.triangulate_float32(points, ends).reshape(-1, 3):
            triangles.append(points[triangle] + [across, 0])
        across += wide + 0.02
    triangles = np.array(triangles)
    first = triangles[:, :, 0].min()
    return triangles - [first, 0], triangles[:, :, 0].max() - first


def painted(word, middle, high, start, wide, long, road=None, turn=0.0):
    """`start` is the lower edge of the word along the road, and `turn` goes around the middle of the track."""
    triangles, across = flat(word)
    drawn = []
    if road:
        ends = [(-0.16, -0.6), (-0.16, long + 0.6), (0.16, long + 0.6), (0.16, -0.6)]
        corners = [(middle[0] + x, high + 0.035, start + z) for x, z in ends]
        drawn += [(corners[:3], road), ([corners[0], *corners[2:]], road)]
    for triangle in triangles:
        corners = [(middle[1] + (x / across - 0.5) * wide, high + 0.06, start + y * long) for x, y in triangle]
        turned = [(x * math.cos(turn) + z * math.sin(turn), y, z * math.cos(turn) - x * math.sin(turn)) for x, y, z in corners]
        a, b, c = (np.array(corner) for corner in turned)
        drawn.append(((a, b, c) if np.cross(b - a, c - a)[1] > 0 else (a, c, b), INK))
    return [" ".join(f"{n:.4f}" for n in (*np.ravel(corners), *linear(colour))) for corners, colour in drawn]


def preview(tool, out, options, shapes=()):
    with tempfile.NamedTemporaryFile("w", suffix=".txt") as file:
        file.write("\n".join(shapes) + "\n")
        file.flush()
        asked = [f"{name}={value}" for name, value in options.items()]
        if shapes:
            asked.append(f"shapes={file.name}")
        return subprocess.run([tool, out, *asked], check=True, capture_output=True, text=True).stdout


def on_road(tool, out, size, lines, piece, start, car, wide, aside=0.0, road=None, **world):
    """`lines` are a word, how wide it is and how long, from the nearest. They begin `start` metres into the
    piece of road with the number `piece`, or before its end when less than 0. `car` is metres before the end of the piece it leaves."""
    listed = preview(tool, "/dev/null", {**world, "width": 20, "height": 40, "list": 1}).split("\n")
    pieces = [[float(n) for n in line.split()] for line in listed if line and line[0].isdigit()]
    first, last, middle, across, high = pieces[piece]
    at, shapes = (first if start >= 0 else last) + start, []
    for word, share, long in lines:
        shapes += painted(word, (middle, middle + aside), high, at, across * wide * share, long, road or ROAD[world["biome"]])
        at += long + 1.2
    leaves = pieces[piece - 1][1] if start >= 0 else last
    preview(tool, out, {**size, **world, "z": leaves - car}, shapes)


def workshop(tool, out, size):
    """From the side the workshop shows the wings from, and further away, so that the word has room."""
    turn, down, away = math.radians(150), math.radians(38), 9
    eye = (-away * math.sin(turn) * math.cos(down), 0.8 + away * math.sin(down), -away * math.cos(turn) * math.cos(down))
    options = {"workshop": 1, "changes": "spoiler,lamps,turbo", "adding": "wings", "after": 0.24}
    options |= {"eye": ",".join(f"{n:.3f}" for n in eye), "at": "0,-0.8,0", "zoom": 0.74}
    preview(tool, out, size | options, painted("REBUILD", (0, 0), -0.05, -3.15, 4.0, 1.65, turn=turn))


def main():
    tool, folder = sys.argv[1], Path(sys.argv[2])
    width, height = sys.argv[3:5] or (1320, 2868)
    size = {"width": width, "height": height, "fine": 2}
    folder.mkdir(parents=True, exist_ok=True)
    day = {"altitude": 36, "azimuth": 205, "weather": "none"}
    evening = {"altitude": 8, "azimuth": 240, "weather": "none"}
    drop = {"seed": 34, "trait": "bumps", "jump": 1}
    pictures = {
        "1-leap": lambda out: on_road(
            tool, out, size, [("LEAP", 1, 12)], 2, 2.5, 3, 0.8, -0.5, biome="canyon", frames=22, **drop, **day),
        "2-fall": lambda out: on_road(
            tool, out, size, [("FALL", 1, 10)], 2, 2.5, 6, 0.72, 0.8, biome="roofs", seed=2, steer=0, frames=27, **evening),
        "3-rebuild": lambda out: workshop(tool, out, size),
        "4-choose": lambda out: on_road(
            tool, out, size, [("CHOOSE", 1, 12)], 6, -17, 24, 0.84, biome="forest", seed=9, **{**day, "altitude": 45}),
        "5-glide": lambda out: on_road(
            tool, out, size, [("GLIDE", 1, 11)], 2, 1.5, 3, 0.82, -0.5, biome="peaks", frames=17, **drop,
            changes="wings", level=2, altitude=24, azimuth=110, weather="rain"),
        "6-hold-on": lambda out: on_road(
            tool, out, size, [("ON", 0.6, 6), ("HOLD", 0.95, 6)], 2, 2.5, 3, 0.9, road=WET, biome="sea", frames=24,
            **{**drop, "seed": 17}, altitude=30, azimuth=200, weather="rain,windy"),
        "7-keep-going": lambda out: on_road(
            tool, out, size, [("GOING", 1, 6), ("KEEP", 0.92, 6)], 2, 2.5, 3, 0.74, -0.75, biome="roofs", frames=22, **drop,
            altitude=-16, azimuth=330, weather="none", parts=1),
        "8-again": lambda out: on_road(
            tool, out, size, [("AGAIN", 1, 11)], 1, -13.5, 26, 0.86, biome="desert", seed=5, jump=1, frames=8,
            altitude=6, azimuth=258, weather="none"),
    }
    for name, draw in pictures.items():
        out = folder / f"{name}.png"
        draw(str(out))
        # Apple takes no picture with transparency.
        Image.open(out).convert("RGB").save(out)
        print(out)


main()
