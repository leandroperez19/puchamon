"""Helpers shared by the map builders (tools/build_maps_*.py)."""
import json


def grid(w, h, fill="."):
    return [[fill] * w for _ in range(h)]


def rect(g, x, y, w, h, ch):
    for yy in range(y, y + h):
        for xx in range(x, x + w):
            g[yy][xx] = ch


def border(g, ch="T"):
    h, w = len(g), len(g[0])
    for x in range(w):
        g[0][x] = g[h - 1][x] = ch
    for y in range(h):
        g[y][0] = g[y][w - 1] = ch


def stamp(g, stamps, sprite, x, y, w, h, ch="#"):
    rect(g, x, y, w, h, ch)
    stamps.append({"sprite": sprite, "at": [x, y]})


def house(g, stamps, sprite, x, y, w=4):
    stamp(g, stamps, sprite, x, y, w, 3)
    g[y + 2][x + 1] = "D"
    return (x + 1, y + 2)


def save(path, data):
    data["rows"] = ["".join(r) for r in data["rows"]]
    with open(path, "w", encoding="utf-8") as f:
        json.dump(data, f, ensure_ascii=False, indent="\t")
        f.write("\n")
