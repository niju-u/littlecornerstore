"""Writes the building and prop scenes for world map Stage A (WORLD_MAP.md).

Each scene is a StaticBody2D with its origin at the base (the floor contact point,
centred), a Sprite, a collision box and its interaction areas: a MapDoor for doors,
an Interactable for things to look at, a FurnitureShop for Henrik's counter. Per-map
text and door targets are set in data/maps/<map>_props.json ("set"), so one scene
serves every instance.

Run from the project folder:  python tools/make_district_scenes.py
"""
import os

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))

SCRIPTS = {
    "door": "res://scripts/objects/map_door.gd",
    "look": "res://scripts/objects/interactable.gd",
    "shop": "res://scripts/store/furniture_shop.gd",
    "variant": "res://scripts/objects/prop_variant.gd",
}


def _q(text):
    return '"' + text.replace("\\", "\\\\").replace('"', '\\"') + '"'


def scene(path, root, texture, offset, body, areas=(), hframes=1, variant=False):
    """body = (w, h, x, y) or None; areas = [(node, kind, prompt, (x, y), (w, h), messages, prompt_offset_y)]."""
    res = ['[ext_resource type="Texture2D" path="%s" id="1_tex"]' % texture]
    used = sorted({a[1] for a in areas} | ({"variant"} if variant else set()))
    ids = {}
    for i, kind in enumerate(used):
        ids[kind] = "%d_%s" % (i + 2, kind)
        res.append('[ext_resource type="Script" path="%s" id="%s"]' % (SCRIPTS[kind], ids[kind]))
    subs = []
    if body:
        subs.append('[sub_resource type="RectangleShape2D" id="RectangleShape2D_body"]\nsize = Vector2(%d, %d)' % body[:2])
    for i, a in enumerate(areas):
        subs.append('[sub_resource type="RectangleShape2D" id="RectangleShape2D_i%d"]\nsize = Vector2(%d, %d)' % (i, *a[4]))
    nodes = ['[node name="%s" type="StaticBody2D"]\ncollision_layer = 1\ncollision_mask = 0%s'
             % (root, '\nscript = ExtResource("%s")' % ids["variant"] if variant else "")]
    sprite = '[node name="Sprite" type="Sprite2D" parent="."]\ntexture = ExtResource("1_tex")\ncentered = false\noffset = Vector2(%d, %d)' % offset
    if hframes > 1:
        sprite += "\nhframes = %d" % hframes
    nodes.append(sprite)
    if body:
        nodes.append('[node name="Collision" type="CollisionShape2D" parent="."]\nposition = Vector2(%d, %d)\nshape = SubResource("RectangleShape2D_body")' % body[2:])
    for i, (name, kind, prompt, pos, size, messages, poff) in enumerate(areas):
        lines = ", ".join(_q(m) for m in messages)
        nodes.append(
            '[node name="%s" type="Area2D" parent="."]\nposition = Vector2(%d, %d)\ncollision_layer = 4\n'
            'collision_mask = 0\nmonitoring = false\nscript = ExtResource("%s")\nprompt_text = %s\n'
            'messages = PackedStringArray(%s)\nprompt_offset = Vector2(0, %d)' % (name, pos[0], pos[1], ids[kind], _q(prompt), lines, poff))
        nodes.append('[node name="Shape" type="CollisionShape2D" parent="%s"]\nshape = SubResource("RectangleShape2D_i%d")' % (name, i))
    text = "[gd_scene format=3]\n\n" + "\n".join(res) + "\n\n" + "\n\n".join(subs) + "\n\n" + "\n\n".join(nodes) + "\n"
    full = os.path.join(ROOT, path)
    os.makedirs(os.path.dirname(full), exist_ok=True)
    with open(full, "w", newline="\n", encoding="utf-8") as f:
        f.write(text)


B = "res://assets/environments/buildings/"
P = "res://assets/environments/props/"
F = "res://assets/environments/furniture/"


def shop144(file, root, door_lines, window_lines):
    scene("scenes/objects/buildings/%s.tscn" % file, root, B + file + ".png", (-72, -128), (144, 84, 0, -42), [
        ("Door", "door", "Open", (0, -3), (24, 8), door_lines, -60),
        ("Window", "look", "Look", (-41, -3), (40, 8), window_lines, -60),
    ])


def main():
    scene("scenes/objects/buildings/dahl_woodworks.tscn", "DahlWoodworks", B + "dahl_woodworks.png", (-88, -144),
          (174, 84, -1, -42), [
              ("Door", "door", "Enter", (-8, -3), (40, 8), [], -70),
              ("Woodpile", "look", "Look", (70, -3), (28, 8),
               ["Planks stacked to dry under the lean-to. Each end is pencilled with a date."], -60),
          ])
    scene("scenes/objects/buildings/house.tscn", "House", B + "houses.png", (-56, -112), (108, 62, 0, -31), [
        ("Door", "door", "Knock", (0, -3), (24, 8), ["Nobody answers."], -60),
    ], hframes=6, variant=True)
    shop144("clinic", "HanamoriClinic", ["\"Hanamori Clinic. Opening hours will be posted soon.\""],
            ["The blinds are drawn. A poster inside says: 'Wash your hands!'"])
    shop144("restaurant", "CasaSofia", ["A card on the door: \"Casa Sofia - we're getting ready for you!\""],
            ["Candles on little tables, and a chalkboard of the day's dishes."])
    shop144("boutique", "RibbonAndLace", ["\"Ribbon & Lace - new season collection coming soon.\""],
            ["Mannequins in bright dresses. One wears a hat with a ribbon the size of a cat."])
    shop144("music_shop", "SantosMusic", ["\"Santos Music - closed for tuning. Back soon!\""],
            ["Guitars on stands, and a drum kit with a 'Please try me' sign."])
    shop144("arcade", "StarlightArcade", ["\"Starlight Arcade - grand reopening soon!\""],
            ["Rows of cabinets glow in the dark. One screen shows a high score: 'ELIAS'."])
    scene("scenes/objects/buildings/mechanic.tscn", "HanamoriAuto", B + "mechanic.png", (-88, -128), (176, 84, 0, -42), [
        ("Door", "door", "Open", (-62, -3), (24, 8), ["\"Hanamori Auto - back in five minutes.\" The note looks old."], -60),
        ("Garage", "look", "Look", (16, -3), (80, 8), ["A red car with its bonnet open waits inside. Someone's toolbox is open beside it."], -60),
    ])
    scene("scenes/objects/props/market_stall.tscn", "MarketStall", P + "market_stalls.png", (-24, -44), (42, 10, 0, -5), [
        ("Interactable", "look", "Look", (0, 4), (40, 10), ["A market stall, packed away until the weekend."], -46),
    ], hframes=3, variant=True)
    scene("scenes/objects/props/road_barrier.tscn", "RoadBarrier", P + "road_barrier.png", (-24, -30), (44, 6, 0, -3), [
        ("Interactable", "look", "Read", (0, 4), (44, 12), ["\"Road closed for repairs.\""], -36),
    ], hframes=2, variant=True)
    scene("scenes/objects/furniture/workbench.tscn", "Workbench", F + "workbench.png", (-32, -38), (60, 12, 0, -6), [
        ("Interactable", "look", "Look", (0, 4), (56, 12), ["Henrik's workbench. A board is clamped in the vise, half planed.",
                                                             "The shavings smell like pine and summer."], -42),
    ])
    scene("scenes/objects/furniture/tool_wall.tscn", "ToolWall", F + "tool_wall.png", (-24, -28), None, [
        ("Interactable", "look", "Look", (0, 6), (44, 12), ["Saws, chisels and squares, each hanging on its own outline.",
                                                            "One outline is empty. Its saw is on the workbench."], -32),
    ])
    scene("scenes/objects/furniture/lumber_rack.tscn", "LumberRack", F + "lumber_rack.png", (-20, -46), (36, 10, 0, -5), [
        ("Interactable", "look", "Look", (0, 4), (36, 12), ["Oak, cedar and pine, sorted by length. A label reads: 'Shelves - do not touch!'"], -50),
    ])
    scene("scenes/objects/furniture/lathe.tscn", "Lathe", F + "lathe.png", (-20, -30), (36, 10, 0, -5), [
        ("Interactable", "look", "Look", (0, 4), (36, 12), ["A wood lathe with a half-turned table leg still in it."], -34),
    ])
    scene("scenes/objects/furniture/wood_counter.tscn", "WoodCounter", F + "wood_counter.png", (-32, -30), (60, 12, 0, -6), [
        ("Shop", "shop", "Shop", (0, 6), (56, 14), [], -48),
    ])
    scene("scenes/objects/furniture/furniture_samples.tscn", "FurnitureSamples", F + "furniture_samples.png", (-28, -38), (52, 10, 0, -5), [
        ("Interactable", "look", "Look", (0, 4), (52, 12), ["A chair, a stool and a little shelf, all made here. Not a nail in sight."], -42),
    ])


if __name__ == "__main__":
    main()
    print("District scenes written.")
