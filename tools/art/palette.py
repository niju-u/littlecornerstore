"""The Little Corner Store master palette: dark monochrome / gothic-cute.

Near-greyscale with a faint violet tint, matching the player sprite. Dusty
pink is the one accent (blossoms, flowers, UI highlights). Corner Stop keeps a
muted green/orange/red brand as the town's quiet splash of colour. ART_GUIDE.md documents these colors.

Add new colors here (never inline hex values in generators) so all art stays cohesive.
"""

PALETTE = {
    # Neutrals and outline
    "outline": "#1a171c",
    "ink": "#26222a",
    "white": "#f2eff3",
    "cream": "#e4dfe6",
    "cream_sh": "#c9c3cc",
    # Grass
    "grass": "#4c514d",
    "grass_lt": "#5a605b",
    "grass_dk": "#404441",
    "grass_dkr": "#343835",
    "grass_hi": "#727a73",
    # Dirt path
    "dirt": "#8d888c",
    "dirt_lt": "#a19ca0",
    "dirt_dk": "#757076",
    "dirt_dkr": "#5f5a62",
    # Stone sidewalk
    "stone": "#a9a6ad",
    "stone_lt": "#bebbc2",
    "stone_dk": "#89868e",
    "stone_dkr": "#6d6a73",
    "curb_face": "#7c7982",
    "curb_sh": "#504d56",
    # Road
    "asph": "#3e3d44",
    "asph_lt": "#4a4950",
    "asph_dk": "#35343a",
    "asph_sh": "#2a292f",
    "paint": "#d6d3d9",
    "paint_worn": "#97949c",
    # Concrete apron
    "conc": "#8b8890",
    "conc_lt": "#9a979f",
    "conc_dk": "#77747d",
    # Wood
    "wood": "#675e64",
    "wood_lt": "#7c7277",
    "wood_dk": "#514950",
    "wood_dkr": "#3b353a",
    # Brick / soil
    "brick": "#6c5d64",
    "brick_dk": "#54474e",
    "brick_lt": "#827279",
    "soil": "#3b3539",
    "soil_dk": "#2c272b",
    # Foliage
    "leaf": "#3f4540",
    "leaf_lt": "#515852",
    "leaf_dk": "#313632",
    "leaf_dkr": "#25292a",
    "leaf_hi": "#6b736c",
    "blossom": "#c497a5",
    "blossom_lt": "#d9b5c0",
    "blossom_dk": "#a47785",
    "blossom_dkr": "#7f5c69",
    "trunk": "#474046",
    "trunk_lt": "#595157",
    "trunk_dk": "#332e35",
    # Flowers
    "flower_pink": "#c68c9e",
    "flower_yel": "#d5cfc4",
    "flower_wht": "#ebe7ed",
    "flower_pur": "#8c7e97",
    "flower_red": "#a5697a",
    "flower_ctr": "#d3c4a6",
    # Corner Stop brand (original)
    "cs_green": "#4d7a64",
    "cs_green_dk": "#3a5e4d",
    "cs_green_lt": "#6c9781",
    "cs_orange": "#c08859",
    "cs_orange_dk": "#9c6a43",
    "cs_red": "#a65853",
    "cs_red_dk": "#83443f",
    # Building surfaces
    "wall": "#c6c1c9",
    "wall_sh": "#aba5b0",
    "wall_dk": "#8f8994",
    "plaster": "#d0cbd3",
    "glass": "#6c7a89",
    "glass_lt": "#a3afbc",
    "glass_dk": "#525e6c",
    "glass_dkr": "#414a56",
    "metal": "#87858c",
    "metal_lt": "#adabb2",
    "metal_dk": "#625f67",
    "roof_flat": "#75727a",
    "roof_flat_lt": "#86838b",
    "roof_flat_dk": "#5f5c64",
    "roof_tile": "#3b3843",
    "roof_tile_lt": "#4b4854",
    "roof_tile_dk": "#2d2a34",
    "roof_tile_hi": "#635f6d",
    # Corner Stop's machiya-style front (user request, 2026-12-07): slate plaster upper
    # floor, warm cedar sign beam, dark wooden posts and lattice slats.
    "machiya_wall": "#43474e",
    "machiya_wall_lt": "#52565e",
    "machiya_wall_dk": "#33363c",
    "machiya_beam": "#8c5b36",
    "machiya_beam_lt": "#a6714a",
    "machiya_beam_dk": "#6a4228",
    "machiya_post": "#4a3528",
    "machiya_post_lt": "#604535",
    "machiya_slat": "#6e6258",
    "machiya_gap": "#211d1b",
    "machiya_dark": "#2c2b30",
    "machiya_dark_lt": "#3b3a40",
    "machiya_dark_dk": "#1f1e22",
    "sign_lit": "#f4f1e6",
    "sign_lit_sh": "#dcd6c4",
    "rust": "#76605a",
    "grime": "#9f9996",
    # Characters
    "skin": "#f3cba5",
    "skin_sh": "#dca883",
    "hair": "#7c4a34",
    "hair_lt": "#9c6446",
    "hair_dk": "#57311f",
    "shirt": "#5aa6a0",
    "shirt_sh": "#468a85",
    "shirt_lt": "#79c0b8",
    "pants": "#40507a",
    "pants_sh": "#33405f",
    "shoe": "#5a4034",
    "shoe_lt": "#76564a",
    "eye": "#2e2430",
    "eye_hi": "#fbf7ee",
    "blush": "#f1a3a0",
    "mouth": "#b0645a",
    # Ground details (decals)
    "puddle": "#2a2b35",
    "puddle_lt": "#5d6374",
    "puddle_hi": "#9aa1b3",
    "moss": "#566050",
    "moss_dk": "#434b3f",
    "mushroom": "#e2dce3",
    "mushroom_sh": "#b6aeb8",
    "mushroom_cap": "#b88a98",
    "wire": "#1d1b21",
    # Animals
    "cat": "#1e1b21",
    "cat_lt": "#37333c",
    "cat_eye": "#d8c27c",
    # Lights / misc
    "lamp_glow": "#efe0b6",
    "pole": "#2d2b32",
    "pole_lt": "#434149",
    "paper": "#e3dfe5",
    "paper_sh": "#c5c0c8",
    "sky_top": "#2f2c36",
    "sky_mid": "#4a4653",
    "sky_low": "#76717e",
    "hill_far": "#3e3b45",
    "hill_near": "#33313a",
    "cloud": "#8d8896",
    "cloud_sh": "#67626f",
    # Extra trees
    "maple": "#94606a",
    "maple_lt": "#ad7782",
    "maple_dk": "#744a54",
    "maple_dkr": "#56363f",
    "ginkgo": "#aaa07e",
    "ginkgo_lt": "#c1b893",
    "ginkgo_dk": "#8a8164",
    "ginkgo_dkr": "#6a634c",
    "cedar": "#363d39",
    "cedar_lt": "#47504a",
    "cedar_dk": "#2a302d",
    # Interiors (Milestone 2)
    "wallcap": "#2b2830",
    "wallcap_rim": "#47424d",
    "wallcap_hi": "#5d5866",
    "plaster_in": "#b9b2b4",
    "plaster_in_lt": "#c8c2c4",
    "plaster_in_sh": "#9f989b",
    "tile_wht": "#d4d1d7",
    "tile_wht_sh": "#b5b1b9",
    "grout": "#9a96a0",
    "floor_wood": "#5e5458",
    "floor_wood_lt": "#6f6468",
    "floor_wood_dk": "#4b4246",
    "floor_gap": "#352f33",
    "vinyl": "#b2afb6",
    "vinyl_lt": "#c3c0c7",
    "vinyl_dk": "#98959e",
    "tatami": "#878672",
    "tatami_lt": "#979681",
    "tatami_dk": "#706f5d",
    "tatami_edge": "#38363f",
    "dust": "#a8a4ac",
    "fabric": "#5c5566",
    "fabric_lt": "#716a7c",
    "fabric_dk": "#47414f",
    "quilt": "#b08f9b",
    "quilt_dk": "#8f707c",
    "screen": "#3a4552",
    "screen_lt": "#56667a",
    "led": "#9fd1b0",
    "warm_light": "#e9d39f",
    # Product packaging (Milestone 3). Deliberately bright so stock pops on the shelves.
    "pk_tea": "#5f9a52",
    "pk_tea_dk": "#3f7238",
    "pk_soda": "#d9524a",
    "pk_soda_dk": "#a83a35",
    "pk_milk": "#d9b48a",
    "pk_milk_dk": "#a9835f",
    "pk_water": "#7fb6de",
    "pk_water_dk": "#5389b3",
    "pk_chips": "#e8b33c",
    "pk_chips_dk": "#b9862a",
    "pk_choco": "#7a4a35",
    "pk_choco_dk": "#573223",
    "pk_candy": "#e07fb0",
    "pk_candy_dk": "#b25a87",
    "pk_melon": "#d8c36a",
    "pk_melon_dk": "#a99442",
    "pk_noodle": "#e7e1d6",
    "pk_noodle_dk": "#bfb7a8",
    "pk_curry": "#cf7a2e",
    "pk_curry_dk": "#9e5920",
    "pk_rice": "#f4f1ea",
    "pk_rice_sh": "#d3cdc2",
    "pk_nori": "#26352b",
    "pk_salmon": "#ef8f6c",
    "pk_tuna": "#c9b9a1",
    "pk_egg": "#f2d468",
    "pk_bread": "#e2c08f",
    "pk_bread_dk": "#b98f5c",
    "pk_bento": "#3b3438",
    "pk_karaage": "#c27a3c",
    "pk_tissue": "#8fc4cf",
    "pk_tissue_dk": "#629aa6",
    "pk_soap": "#b49ad8",
    "pk_soap_dk": "#8670ad",
    "pk_pen": "#3f62b3",
    "pk_pen_dk": "#2c4787",
    "box_card": "#b08458",
    "box_card_lt": "#c69a6c",
    "box_card_dk": "#8c6642",
    "box_card_dkr": "#6c4d31",
    "box_tape": "#d8c49c",
    # UI: "tube" frames (2026-12-07) in the game's own UI palette (user request,
    # 2026-12-07): charcoal pipes shaded like a cylinder around a dark fill, light text,
    # the dusty-pink accent for hover and selection.
    "ui_border": "#0e0c10",
    "ui_tube_dk": "#211e25",
    "ui_wood": "#2e2b34",
    "ui_wood_lt": "#4a4652",
    "ui_tube_hi": "#6e6977",
    "ui_fill": "#1c1a20",
    "ui_fill_sh": "#141217",
    "ui_hover": "#423d4a",
    "ui_disabled": "#3a3740",
    "ui_text": "#e8e4ea",
    "ui_accent": "#d3a0b1",
    "ui_accent_dk": "#a87584",
    "ui_muted": "#77727d",
    "ui_slot": "#2a2730",
    "ui_slot_edge": "#4a4652",
    "ui_slot_sh": "#18161b",
    "ui_slot_locked": "#1f1d23",
    "ui_slot_locked_dk": "#2c2931",
}

SHADOW = (46, 36, 48, 80)


# ---------------------------------------------------------------- vibrance
# PALETTE above sets each color's *lightness* (the near-monochrome value
# structure). TINTS adds color on top: every name starting with a prefix gets
# that hue and saturation while keeping its lightness, so shading and contrast
# never change. Longest prefix wins. Set VIBRANCE = 0 to return to the
# monochrome look, or raise it for more color. UI colors are deliberately untinted.
VIBRANCE = 1.0

TINTS = {
    # prefix: (hue in degrees, saturation 0-1, lightness multiplier)
    "grass": (102, 0.30, 1.08),
    "leaf": (118, 0.27, 1.06),
    "moss": (95, 0.30, 1.0),
    "cedar": (140, 0.26, 1.05),
    "maple": (354, 0.46, 1.02),
    "ginkgo": (47, 0.50, 1.02),
    "blossom": (340, 0.48, 1.02),
    "flower_pink": (338, 0.55, 1.0),
    "flower_yel": (48, 0.62, 1.0),
    "flower_pur": (272, 0.36, 1.03),
    "flower_red": (352, 0.50, 1.0),
    "flower_ctr": (44, 0.58, 1.0),
    "mushroom_cap": (345, 0.40, 1.0),
    "dirt": (32, 0.19, 1.03),
    "soil": (24, 0.20, 1.0),
    "stone": (222, 0.08, 1.0),
    "curb": (222, 0.08, 1.0),
    "conc": (215, 0.06, 1.0),
    "asph": (232, 0.09, 1.0),
    "wood": (24, 0.26, 1.02),
    "trunk": (22, 0.20, 1.03),
    "floor_wood": (24, 0.30, 1.04),
    "floor_gap": (20, 0.20, 1.0),
    "brick": (8, 0.34, 1.02),
    "rust": (18, 0.32, 1.0),
    "cs_green": (152, 0.42, 1.0),
    "cs_orange": (28, 0.62, 1.0),
    "cs_red": (4, 0.52, 1.0),
    "wall": (36, 0.12, 1.0),
    "plaster": (36, 0.14, 1.0),
    "plaster_in": (30, 0.16, 1.0),
    "glass": (204, 0.30, 1.02),
    "metal": (212, 0.07, 1.0),
    "roof_flat": (212, 0.07, 1.0),
    "roof_tile": (222, 0.24, 1.08),
    "puddle": (218, 0.22, 1.0),
    "lamp_glow": (44, 0.68, 1.0),
    "warm_light": (42, 0.62, 1.0),
    "sky": (256, 0.24, 1.0),
    "hill": (248, 0.16, 1.0),
    "cloud": (252, 0.12, 1.0),
    "tatami": (58, 0.20, 1.02),
    "tatami_edge": (150, 0.22, 1.0),
    "vinyl": (210, 0.05, 1.0),
    "fabric": (264, 0.22, 1.02),
    "quilt": (344, 0.36, 1.02),
    "screen": (208, 0.30, 1.0),
    "wallcap": (262, 0.10, 1.0),
    "cream": (38, 0.18, 1.0),
}


def _hex(h):
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255)


def _tint(name, rgba):
    import colorsys
    prefix = max((p for p in TINTS if name.startswith(p)), key=len, default=None)
    if prefix is None or VIBRANCE <= 0:
        return rgba
    hue, sat, light_mult = TINTS[prefix]
    r, g, b, a = rgba
    _, l, s0 = colorsys.rgb_to_hls(r / 255, g / 255, b / 255)
    l = min(1.0, l * (1 + (light_mult - 1) * VIBRANCE))
    s = s0 + (min(1.0, sat * VIBRANCE) - s0) * min(1.0, VIBRANCE)
    r, g, b = colorsys.hls_to_rgb(hue / 360, l, max(0.0, s))
    return (round(r * 255), round(g * 255), round(b * 255), a)


_CACHE = {k: _tint(k, _hex(v)) for k, v in PALETTE.items()}


def color(c):
    """Accepts a palette name, '#rrggbb', or an RGBA tuple."""
    if isinstance(c, tuple):
        return c if len(c) == 4 else (*c, 255)
    if c in _CACHE:
        return _CACHE[c]
    if isinstance(c, str) and c.startswith("#"):
        return _hex(c)
    raise KeyError("Unknown color: %r" % (c,))
