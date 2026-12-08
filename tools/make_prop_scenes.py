"""Writes the .tscn prop scenes added in Milestone 2 (furniture, wall decor, shops,
square landmarks) from the specs below, so their sprite offsets, collision and
interaction zones stay consistent with the generated art.

    python tools/make_prop_scenes.py

Conventions (same as the Milestone 1 props):
- The node origin is the prop's base: where it touches the floor.
- `offset` is the sprite's top-left relative to the base (Sprite2D centered = false).
- `body` is a (w, h) footprint whose bottom edge sits on the base. None = no collision.
- Interactables are Area2D children on layer 3; `door` ones use MapDoor.
Per-map text and door targets are overridden in data/maps/<id>_props.json via "set".
"""
import os

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
SCRIPTS = {
    "variant": "res://scripts/objects/prop_variant.gd",
    "interactable": "res://scripts/objects/interactable.gd",
    "door": "res://scripts/objects/map_door.gd",
    "shelf": "res://scripts/store/shelf.gd",
    "rack": "res://scripts/store/storage_rack.gd",
    "terminal": "res://scripts/store/order_terminal.gd",
    "furniture": "res://scripts/store/furniture.gd",
}

# Section 4B: movable store fixtures get a Furniture child (kind = data/store/furniture.json).
FURNITURE_KINDS = {
    "scenes/store/stock_shelf.tscn": "stock_shelf",
    "scenes/store/stock_fridge.tscn": "stock_fridge",
    "scenes/store/fresh_chiller.tscn": "fresh_chiller",
    "scenes/store/candy_display.tscn": "candy_display",
    "scenes/store/display_rack.tscn": "display_rack",
    "scenes/store/storage_rack.tscn": "storage_rack",
    "scenes/store/tier_shelf_small.tscn": "tier_shelf_small",
    "scenes/store/tier_shelf_medium.tscn": "tier_shelf_medium",
    "scenes/store/tier_shelf_large.tscn": "tier_shelf_large",
}


def _q(text):
    return '"%s"' % text.replace("\\", "\\\\").replace('"', '\\"')


def _strings(lines):
    return "PackedStringArray(%s)" % ", ".join(_q(l) for l in lines)


def write_scene(path, node, texture, offset, body=None, hframes=1, interacts=()):
    variant = hframes > 1
    ext = [("Texture2D", texture, "1_tex")]
    if variant:
        ext.append(("Script", SCRIPTS["variant"], "2_variant"))
    kinds = sorted({i.get("kind", "interactable") for i in interacts})
    for k in kinds:
        ext.append(("Script", SCRIPTS[k], "3_" + k))
    furniture = FURNITURE_KINDS.get(path)
    if furniture:
        ext.append(("Script", SCRIPTS["furniture"], "4_furniture"))
    out = ["[gd_scene format=3]", ""]
    for typ, p, rid in ext:
        out.append('[ext_resource type="%s" path="%s" id="%s"]' % (typ, p, rid))
    if body:
        out += ["", '[sub_resource type="RectangleShape2D" id="RectangleShape2D_body"]', "size = Vector2(%d, %d)" % body]
    for n, i in enumerate(interacts):
        out += ["", '[sub_resource type="RectangleShape2D" id="RectangleShape2D_i%d"]' % n, "size = Vector2(%d, %d)" % i["size"]]
    out += ["", '[node name="%s" type="StaticBody2D"]' % node, "collision_layer = 1", "collision_mask = 0"]
    if variant:
        out.append('script = ExtResource("2_variant")')
    out += ["", '[node name="Sprite" type="Sprite2D" parent="."]', 'texture = ExtResource("1_tex")',
            "centered = false", "offset = Vector2(%d, %d)" % offset]
    if variant:
        out.append("hframes = %d" % hframes)
    if body:
        out += ["", '[node name="Collision" type="CollisionShape2D" parent="."]',
                "position = Vector2(0, %d)" % (-(body[1] // 2)), 'shape = SubResource("RectangleShape2D_body")']
    for n, i in enumerate(interacts):
        kind = i.get("kind", "interactable")
        out += ["", '[node name="%s" type="Area2D" parent="."]' % i.get("name", "Interactable"),
                "position = Vector2(%d, %d)" % i.get("pos", (0, 0)),
                "collision_layer = 4", "collision_mask = 0", "monitoring = false",
                'script = ExtResource("3_%s")' % kind, "prompt_text = %s" % _q(i.get("prompt", "Check"))]
        if i.get("messages"):
            out.append("messages = %s" % _strings(i["messages"]))
        if i.get("first_time"):
            out.append("first_time_messages = %s" % _strings(i["first_time"]))
            out.append("seen_flag = %s" % _q(i["flag"]))
        out.append("prompt_offset = Vector2(%d, %d)" % i.get("prompt_offset", (0, -28)))
        out += ["", '[node name="Shape" type="CollisionShape2D" parent="%s"]' % i.get("name", "Interactable"),
                'shape = SubResource("RectangleShape2D_i%d")' % n]
    if furniture:
        out += ["", '[node name="Furniture" type="Node" parent="."]', 'script = ExtResource("4_furniture")',
                "kind = %s" % _q(furniture)]
    full = os.path.join(ROOT, path)
    os.makedirs(os.path.dirname(full), exist_ok=True)
    with open(full, "w", newline="\n") as f:
        f.write("\n".join(out) + "\n")


def look(messages, size, prompt="Check", y=6, prompt_y=-40, **extra):
    d = {"messages": messages, "size": size, "prompt": prompt, "pos": (0, y), "prompt_offset": (0, prompt_y)}
    d.update(extra)
    return d


F = "res://assets/environments/furniture/"
B = "res://assets/environments/buildings/"
P = "res://assets/environments/props/"
FURN = "scenes/objects/furniture/"

SPECS = [
    # ---- Corner Stop interior
    (FURN + "store_shelf.tscn", "StoreShelf", F + "store_shelf.png", (-24, -42), (44, 12), 3,
     [look(["Empty shelves, waiting for stock."], (44, 18), "Look", 4, -48)]),
    (FURN + "drink_fridge.tscn", "DrinkFridge", F + "drink_fridge.png", (-16, -56), (30, 10), 2,
     [look(["This one hums along. Empty, but cold."], (30, 16), "Check", 4, -62)]),
    (FURN + "checkout_counter.tscn", "CheckoutCounter", F + "checkout_counter.png", (-44, -46), (84, 16), 1,
     [look(["The old register. It still works if you press the keys firmly.",
            "The counter will be busy once there's stock to sell."], (44, 24), "Check", 0, -50,
           name="Register",
           first_time=["The register is hiding under a dust sheet.",
                       "Taped to the drawer, a little card: \"Be kind to her, she sticks. - K.\""],
           flag="checked_old_register")]),
    (FURN + "magazine_rack.tscn", "MagazineRack", F + "magazine_rack.png", (-16, -38), (28, 8), 1,
     [look(["Faded magazines from years ago.", "Someone half finished a crossword in very neat handwriting."],
           (28, 14), "Look", 4, -44)]),
    (FURN + "open_chiller.tscn", "OpenChiller", F + "open_chiller.png", (-26, -34), (48, 12), 1,
     [look(["The bento and onigiri chiller, switched off.", "A sticker on the side: \"Deliveries 6 AM. Don't be late!\""],
           (48, 18), "Look", 4, -40)]),
    (FURN + "cardboard_boxes.tscn", "CardboardBoxes", F + "cardboard_boxes.png", (-16, -30), (28, 10), 2,
     [look(["Boxes and more boxes."], (28, 16), "Check", 4, -36)]),
    (FURN + "mop_bucket.tscn", "MopBucket", F + "mop_bucket.png", (-10, -30), (12, 6), 1, []),
    (FURN + "storage_rack.tscn", "StorageRack", F + "storage_rack.png", (-24, -50), (44, 8), 1,
     [look(["Receipt rolls, paper bags and price stickers. Useful later."], (44, 14), "Look", 4, -56)]),
    (FURN + "back_door.tscn", "BackDoor", F + "back_door.png", (-14, -34), None, 1,
     [look(["The delivery door. The lock has rusted shut.",
            "It will need fixing before any supplier can deliver here."], (24, 12), "Open", 6, -40,
           name="Door", kind="door")]),
    (FURN + "wall_decor.tscn", "WallDecor", F + "wall_decor.png", (-16, -26), None, 7, []),
    (FURN + "wall_photo.tscn", "WallPhoto", F + "wall_decor.png", (-16, -26), None, 7,
     [look(["A faded photo of two people in front of Corner Stop on opening day.",
            "Written on the frame: \"Day one. - K.\""], (24, 12), "Look", 6, -32)]),
    # ---- cottage interior
    (FURN + "bed.tscn", "Bed", F + "bed.png", (-16, -50), (28, 40), 1,
     [look(["Your bed, made up with a quilt that was already here.", "It's not time to sleep yet."],
           (28, 12), "Rest", 6, -56)]),
    (FURN + "wardrobe.tscn", "Wardrobe", F + "wardrobe.png", (-16, -50), (28, 10), 1,
     [look(["Your clothes, still half in their bags.", "You'll sort out a proper outfit later."],
           (28, 14), "Open", 4, -56)]),
    (FURN + "kitchen_counter.tscn", "KitchenCounter", F + "kitchen_counter.png", (-32, -42), (60, 14), 1,
     [look(["A small kitchen. The kettle still works.", "You make a cup of tea. That helps."],
           (56, 16), "Use", 4, -48)]),
    (FURN + "small_fridge.tscn", "SmallFridge", F + "small_fridge.png", (-11, -38), (18, 8), 1,
     [look(["Milk, two eggs, and a jar of pickled plums.", "A note on the jar: \"Welcome! - your neighbors\""],
           (18, 14), "Open", 4, -44)]),
    (FURN + "low_table.tscn", "LowTable", F + "low_table.png", (-26, -29), (30, 8), 1,
     [look(["A low table. Someone left a teapot here for you."], (34, 14), "Look", 4, -34)]),
    (FURN + "bookshelf.tscn", "Bookshelf", F + "bookshelf.png", (-16, -46), (28, 8), 1,
     [look(["Old paperbacks, a recipe book, and a ledger titled \"Corner Stop, Year One\".",
            "The handwriting matches the notes signed K."], (28, 14), "Look", 4, -52)]),
    (FURN + "crt_tv.tscn", "CrtTv", F + "crt_tv.png", (-16, -34), (28, 8), 1,
     [look(["An old TV. It gets the weather channel and a lot of static."], (28, 14), "Watch", 4, -40)]),
    (FURN + "shoe_rack.tscn", "ShoeRack", F + "shoe_rack.png", (-16, -20), (28, 6), 1,
     [look(["Your sneakers, and a pair of guest slippers."], (28, 12), "Look", 4, -26)]),
    (FURN + "rug.tscn", "Rug", F + "rug.png", (-28, -18), None, 2, []),
    # ---- Town Square
    ("scenes/objects/props/fountain.tscn", "Fountain", P + "fountain.png", (-36, -50), (64, 24), 1,
     [look(["Coins glint at the bottom of the fountain.", "People in Hanamori make their wishes here."],
           (68, 30), "Look", 2, -56)]),
    ("scenes/objects/props/town_clock.tscn", "TownClock", P + "town_clock.png", (-12, -62), (6, 4), 1,
     [look(["The town clock. It stopped at 5:30 and nobody has wound it since."], (16, 12), "Look", 4, -68)]),
    ("scenes/objects/props/lumber_cart.tscn", "LumberCart", P + "lumber_cart.png", (-24, -34), (44, 10), 1,
     [look(["Henrik's hand cart. Fresh planks, and a little sample shelf to show off his joinery.",
            "The sign says \"Dahl Woodworks - shelves made to last\"."], (44, 16), "Look", 4, -40)]),
]

SHOP_TEXT = {
    "cafe": ("LanternCafe", ["A card on the door: \"Lantern Cafe - closed today. Fresh beans tomorrow!\"",
                             "It smells faintly of coffee and cinnamon."],
             ["Little cups line the window. A chalk menu lists a 'Hanamori Blend'."]),
    "bookstore": ("HanamoriBooks", ["\"Hanamori Books. Closed. Please return borrowed books through the slot.\"",
                                    "Someone has slipped a poetry book halfway through the slot."],
                  ["Stacks of books, sorted with great care. A handwritten card recommends a book of poems."]),
    "bakery": ("BrooksBakery", ["\"Brooks Bakery - sold out! Back at dawn.\"",
                                "There's a smiley face drawn next to it."],
               ["Golden melon bread in the window. Just looking at it makes you hungry."]),
    "flower_shop": ("PetalAndStem", ["\"Petal & Stem. Closed - the flowers are resting.\""],
                    ["Buckets of flowers in soft pinks and whites. A sign: 'Arrangements for every occasion'."]),
}
for key, (node, door_text, window_text) in SHOP_TEXT.items():
    SPECS.append(("scenes/objects/buildings/%s.tscn" % key, node, B + key + ".png", (-72, -128), (144, 84), 1, [
        look(door_text, (24, 8), "Open", -3, -60, name="Door", kind="door"),
        dict(look(window_text, (40, 8), "Look", -3, -60, name="Window"), pos=(-41, -3)),
    ]))


# ---- Milestone 3: stock-holding fixtures (CLAUDE.md section 4A). Their fixture_id is set
# per instance in the map props JSON, e.g. "set": {"Shelf:fixture_id": "shelf_snacks_a"}.
ST = "res://assets/store/"
STORE = "scenes/store/"
SPECS += [
    (STORE + "stock_shelf.tscn", "StockShelf", ST + "stock_shelf.png", (-24, -48), (44, 12), 3,
     [look([], (44, 18), "Manage", 4, -56, name="Shelf", kind="shelf")]),
    (STORE + "stock_fridge.tscn", "StockFridge", ST + "stock_fridge.png", (-16, -56), (30, 10), 2,
     [look([], (30, 16), "Manage", 4, -62, name="Shelf", kind="shelf")]),
    (STORE + "fresh_chiller.tscn", "FreshChiller", ST + "fresh_chiller.png", (-26, -34), (48, 12), 1,
     [look([], (48, 18), "Manage", 4, -40, name="Shelf", kind="shelf")]),
    (STORE + "candy_display.tscn", "CandyDisplay", ST + "candy_display.png", (-19, -30), (34, 8), 1,
     [look([], (34, 14), "Manage", 4, -36, name="Shelf", kind="shelf")]),
    (STORE + "display_rack.tscn", "DisplayRack", ST + "display_rack.png", (-20, -40), (36, 8), 1,
     [look([], (36, 14), "Manage", 4, -46, name="Shelf", kind="shelf")]),
    (STORE + "storage_rack.tscn", "StorageRack", F + "storage_rack.png", (-24, -50), (44, 8), 1,
     [look([], (44, 14), "Storage", 4, -64, name="Rack", kind="rack")]),
    # Bought shelves (8 / 16 / 24 items), spawned at runtime by BoughtShelves.
    (STORE + "tier_shelf_small.tscn", "TierShelfSmall", ST + "tier_shelf_small.png", (-17, -26), (30, 8), 1,
     [look([], (30, 14), "Manage", 4, -32, name="Shelf", kind="shelf")]),
    (STORE + "tier_shelf_medium.tscn", "TierShelfMedium", ST + "tier_shelf_medium.png", (-17, -38), (30, 8), 1,
     [look([], (30, 14), "Manage", 4, -44, name="Shelf", kind="shelf")]),
    (STORE + "tier_shelf_large.tscn", "TierShelfLarge", ST + "tier_shelf_large.png", (-17, -50), (30, 8), 1,
     [look([], (30, 14), "Manage", 4, -56, name="Shelf", kind="shelf")]),
    (STORE + "order_terminal.tscn", "OrderTerminal", ST + "order_terminal.png", (-16, -38), (28, 8), 1,
     [look([], (28, 14), "Order", 4, -44, name="Terminal", kind="terminal")]),
]


def main():
    for spec in SPECS:
        write_scene(*spec)
    print("Wrote %d prop scenes." % len(SPECS))


if __name__ == "__main__":
    main()
