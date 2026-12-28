"""Fail when a Graphite colour is too faint, or two accents are too alike.

Usage: check-contrast.py SCHEMES.json LIGHT-THEME.toml DARK-THEME.toml
"""

import itertools
import json
import math
import sys
import tomllib

TEXT = 4.4  # any text, on every surface it can appear on
FAINT = 3.0  # line numbers and whitespace; Ghostty's minimum-contrast
DISTANCE = 7.0  # between accents, in OKLab x 100
SURFACES = ["base00", "base01", "base02", "selection"]
ACCENTS = ["base08", "base09", "base0A", "base0B", "base0C", "base0D", "base0E"]
# Lines rather than text.
IGNORED = {"ui.virtual.indent-guide"}


def linear(colour):
    channels = (int(colour.lstrip("#")[i : i + 2], 16) / 255 for i in (0, 2, 4))
    return [c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in channels]


def contrast(a, b):
    a, b = (
        sum(w * c for w, c in zip((0.2126, 0.7152, 0.0722), linear(x))) + 0.05
        for x in (a, b)
    )
    return max(a, b) / min(a, b)


def oklab(colour):
    r, g, b = linear(colour)
    l = (0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b) ** (1 / 3)
    m = (0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b) ** (1 / 3)
    s = (0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b) ** (1 / 3)
    return (
        0.2104542553 * l + 0.793617785 * m - 0.0040720468 * s,
        1.9779984951 * l - 2.428592205 * m + 0.4505937099 * s,
        0.0259040371 * l + 0.7827717662 * m - 0.808675766 * s,
    )


def check(name, scheme, theme):
    problems = []

    def need(what, foreground, background, minimum):
        ratio = contrast(foreground, background)
        if ratio < minimum:
            problems.append(f"{name}: {what} is {ratio:.2f}:1, needs {minimum}:1")

    faint = "#" + scheme["faint"]
    for key, style in theme.items():
        if key in IGNORED or "fg" not in style:
            continue
        minimum = FAINT if style["fg"] == faint else TEXT
        surfaces = {"bg": style["bg"]} if "bg" in style else {s: scheme[s] for s in SURFACES}
        for surface, background in surfaces.items():
            need(f"helix {key} on {surface}", style["fg"], background, minimum)

    # Black (0) and white (7, 15) blend into one of the backgrounds by design.
    for index in [*range(1, 7), *range(8, 15)]:
        need(f"terminal colour {index}", scheme["ansi"][index], scheme["base00"], TEXT)

    for a, b in itertools.combinations(ACCENTS, 2):
        distance = 100 * math.dist(oklab(scheme[a]), oklab(scheme[b]))
        if distance < DISTANCE:
            problems.append(f"{name}: {a} and {b} are {distance:.1f} apart, need {DISTANCE}")
    return problems


schemes = json.load(open(sys.argv[1]))
problems = []
for name, path in zip(("light", "dark"), sys.argv[2:4], strict=True):
    with open(path, "rb") as file:
        problems += check(name, schemes[name], tomllib.load(file))
print("\n".join(problems) or "All Graphite colours are readable and distinct.")
sys.exit(bool(problems))
