"""Points Market Street's building scenes at the new art (tools/art/market.py) and lays
out the street (user, 2026-12-07: "Yes, redraw Market").

The scenes keep their node names, door lines and window lines; only the texture, the
sprite offset, the solid footprint and the positions of the door and the second look spot
change. The map's props, spawns and layout are rewritten here too, so the door spawns
always match the art.

Run from the project folder:  python tools/make_market_scenes.py
(after python tools/art/market.py)
"""
import json
import os
import re
import sys
from collections import OrderedDict

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
sys.path.insert(0, os.path.join(ROOT, "tools", "art"))
import market  # noqa: E402

TEX = "res://assets/environments/market/"
DEPTH = 84            # how far back the solid footprint reaches from the base line

# art name: (scene file, wall x0 in the sprite, wall width, map x of the wall's left edge,
#            map base y, the second look spot's node name)
BUILDINGS = OrderedDict([
    ("dahl_woodworks", ("dahl_woodworks", 16, 190, 56, 208, "Woodpile")),
    ("casa_sofia", ("restaurant", 16, 140, 262, 208, "Window")),
    ("ribbon_and_lace", ("boutique", 16, 124, 420, 208, "Window")),
    ("santos_music", ("music_shop", 16, 132, 628, 208, "Window")),
    ("starlight_arcade", ("arcade", 16, 136, 784, 208, "Window")),
    ("hanamori_auto", ("mechanic", 16, 168, 940, 208, "Garage")),
    ("petal_and_stem", ("flower_shop", 16, 124, 60, 480, "Window")),
    ("lantern_cafe", ("cafe", 16, 132, 220, 480, "Window")),
    ("hanamori_books", ("bookstore", 16, 120, 760, 480, "Window")),
    ("brooks_bakery", ("bakery", 12, 160, 920, 480, "Window")),
])
PROP_NAMES = {"dahl_woodworks": "DahlWoodworks", "restaurant": "CasaSofia", "boutique": "RibbonAndLace",
              "music_shop": "SantosMusic", "arcade": "StarlightArcade", "mechanic": "HanamoriAuto",
              "flower_shop": "PetalAndStem", "cafe": "LanternCafe", "bookstore": "HanamoriBooks",
              "bakery": "BrooksBakery"}
SPAWNS = {"dahl_woodworks": "from_woodworks", "restaurant": "at_restaurant", "boutique": "at_boutique",
          "music_shop": "at_music_shop", "arcade": "at_arcade", "mechanic": "at_mechanic",
          "flower_shop": "at_flower_shop", "cafe": "at_cafe", "bookstore": "at_bookstore", "bakery": "at_bakery"}


def _node_block(text, name):
    """Start and end offsets of a node's property block in a .tscn file."""
    m = re.search(r'\[node name="%s"[^\]]*\]\n' % re.escape(name), text)
    end = text.find("\n[", m.end())
    return m.end(), (len(text) if end < 0 else end)


def _set_in_block(text, node, key, value):
    a, b = _node_block(text, node)
    block = text[a:b]
    if re.search(r"^%s = " % key, block, re.M):
        block = re.sub(r"^%s = .*$" % key, "%s = %s" % (key, value), block, count=1, flags=re.M)
    else:
        block = block.rstrip("\n") + "\n%s = %s\n" % (key, value)
    return text[:a] + block + text[b:]


def patch_scene(art, scene_file, wall_x0, wall_w, second, second_dx):
    anchor, base = market.SPECS[art]
    path = os.path.join(ROOT, "scenes", "objects", "buildings", scene_file + ".tscn")
    text = open(path, encoding="utf-8").read()
    text = re.sub(r'(\[ext_resource type="Texture2D" path=")[^"]+(")', r"\g<1>%s%s.png\2" % (TEX, art), text, count=1)
    text = re.sub(r'(\[sub_resource type="RectangleShape2D" id="RectangleShape2D_body"\]\nsize = )Vector2\([^)]*\)',
                  r"\g<1>Vector2(%d, %d)" % (wall_w, DEPTH), text, count=1)
    root = re.search(r'\[node name="([^"]+)" type="StaticBody2D"\]', text).group(1)
    text = _set_in_block(text, "Sprite", "offset", "Vector2(%d, %d)" % (-anchor, -base))
    centre = wall_x0 + wall_w // 2 - anchor
    text = _set_in_block(text, "Collision", "position", "Vector2(%d, %d)" % (centre, -DEPTH // 2))
    text = _set_in_block(text, "Door", "position", "Vector2(0, -3)")
    if second_dx is not None:
        text = _set_in_block(text, second, "position", "Vector2(%d, -3)" % second_dx)
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write(text)
    return root


def layout():
    p = os.path.join(ROOT, "data", "maps", "market_street_layout.txt")
    lines = open(p, encoding="utf-8").read().split("\n")
    head = [l for l in lines if l.startswith("#")]
    body = [l for l in lines if l and not l.startswith("#")]
    head[0] = "# Little Corner Store - Market Street (70 x 36 tiles, 16 px each)"
    rows = body[:20]
    rows += [".." + "z" * 66 + ".."] * 13                     # the market and the shops' front lane
    rows += [".." + "".join("*" if (i // 6) % 2 == 0 else "z" for i in range(66)) + ".."]
    rows += [".." + "h" * 66 + ".."]
    rows += ["." * 70]
    with open(p, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(head + rows) + "\n")


def props(doors):
    p = os.path.join(ROOT, "data", "maps", "market_street_props.json")
    d = json.load(open(p, encoding="utf-8"), object_pairs_hook=OrderedDict)
    keep = []
    for e in d["props"]:
        name, scene, x, y = e.get("name"), e["scene"], e["x"], e["y"]
        if name in doors:
            e["x"], e["y"] = doors[name]
        elif scene in ("bush", "flower_bush") and (x, y) in ((1100, 200), (60, 150)):
            continue
        elif scene in ("tree", "big_tree") and ((x, y) == (1104, 400) or y == 570):
            continue                                           # the south row is re-added below
        elif scene == "flower_bush" and y == 500:
            continue
        elif scene == "potted_plant":
            e["x"] = {236: 252, 404: 410, 760: 772, 920: 930}.get(x, x)
        elif scene == "bicycle":
            e["x"], e["y"] = 1080, 236
        elif name == "LumberCart":
            e["x"], e["y"] = 420, 420
        elif scene == "trash_bins":
            e["x"] = 700
        elif scene in ("street_lamp", "lamp_post") and y == 318:
            e["x"] = {840: 730, 1060: 1100}.get(x, x)
        elif scene in ("street_lamp", "lamp_post", "planter") and y >= 370:
            continue                                           # the front lane and market are re-added below
        keep.append(e)
    for x in (202, 372, 744, 904, 1104):
        keep.append(OrderedDict([("scene", "lamp_post"), ("x", x), ("y", 492)]))
    for x in (60, 300, 500, 680, 900, 1060):
        keep.append(OrderedDict([("scene", "big_tree"), ("x", x), ("y", 570), ("variant", 1 if x in (300, 900) else 0)]))
    for x, y in ((470, 380), (714, 380), (470, 452), (714, 452)):
        keep.append(OrderedDict([("scene", "planter"), ("x", x), ("y", y)]))
    for x in (400, 780):
        keep.append(OrderedDict([("scene", "flower_bush"), ("x", x), ("y", 500)]))
    # The street furniture in Central Town's style (tools/art/central.py).
    swap = {"tree": "big_tree", "street_lamp": "lamp_post", "bench": "park_bench", "bush": "flower_bush"}
    for e in keep:
        if e["scene"] == "tree":
            e["variant"] = 1 if e.get("variant", 0) in (2, 5) else 0
        if e["scene"] == "bush":
            e.pop("variant", None)
        e["scene"] = swap.get(e["scene"], e["scene"])
    for name in ("big_tree", "lamp_post", "park_bench", "planter", "flower_bush"):
        d["scenes"][name] = "res://scenes/objects/town/%s.tscn" % name
    for old in swap:
        d["scenes"].pop(old, None)
    d["props"] = keep
    for scene_file, spawn in SPAWNS.items():
        x, y = doors[PROP_NAMES[scene_file]]
        d["spawns"][spawn] = OrderedDict([("x", x), ("y", y + 20), ("facing", "down" if spawn == "from_woodworks" else "up")])
    with open(p, "w", encoding="utf-8", newline="\n") as f:
        f.write(json.dumps(d, indent="\t", ensure_ascii=False) + "\n")


def main():
    market.build()
    doors = {}
    for art, (scene_file, x0, w, map_left, base_y, second) in BUILDINGS.items():
        anchor, _ = market.SPECS[art]
        extra = market.EXTRAS[art]
        second_dx = next(iter(extra.values())) if extra else None
        patch_scene(art, scene_file, x0, w, second, second_dx)
        doors[PROP_NAMES[scene_file]] = (map_left - x0 + anchor, base_y)
    layout()
    props(doors)
    for k, v in doors.items():
        print(k, v)


if __name__ == "__main__":
    main()
