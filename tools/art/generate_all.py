"""Regenerates every art asset. Run from anywhere:

    python tools/art/generate_all.py

Requires Pillow. Output paths follow ART_GUIDE.md naming conventions.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import characters  # noqa: E402
import import_player_sheet  # noqa: E402
import font  # noqa: E402
import props  # noqa: E402
import tiles  # noqa: E402
import ui  # noqa: E402
from pixel import Canvas  # noqa: E402

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))


def out(*parts):
    path = os.path.join(ROOT, *parts)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    return path


def main():
    tiles.build(out("assets", "tilesets", "town_tiles.png"), out("assets", "tilesets", "town_tiles.json"))
    # The player sheet comes from the user-supplied source sheet (docs/concept/).
    import_player_sheet.build(output=out("assets", "characters", "player", "player_base.png"))
    import import_customer_sheets  # noqa: E402
    import_customer_sheets.build()
    characters.build_shadow(out("assets", "characters", "shadow.png"))
    characters.lumber_cart(out("assets", "environments", "props", "lumber_cart.png"))
    store = props.corner_stop(out("assets", "environments", "buildings", "corner_stop_exterior.png"))
    cottage = props.cottage(out("assets", "environments", "buildings", "player_cottage.png"))
    props.trees(out("assets", "environments", "props", "trees.png"))
    props.bushes(out("assets", "environments", "props", "bushes.png"))
    props.bench(out("assets", "environments", "props", "bench.png"))
    props.vending_machine(out("assets", "environments", "props", "vending_machine.png"))
    props.mailbox(out("assets", "environments", "props", "mailbox.png"))
    props.street_lamp(out("assets", "environments", "props", "street_lamp.png"))
    props.trash_bins(out("assets", "environments", "props", "trash_bins.png"))
    props.crates(out("assets", "environments", "props", "delivery_crates.png"))
    props.notice_board(out("assets", "environments", "props", "notice_board.png"))
    props.utility_pole(out("assets", "environments", "props", "utility_pole.png"))
    props.potted_plants(out("assets", "environments", "props", "potted_plants.png"))
    props.bicycle(out("assets", "environments", "props", "bicycle.png"))
    props.traffic_mirror(out("assets", "environments", "props", "traffic_mirror.png"))
    props.black_cat(out("assets", "environments", "props", "black_cat.png"))
    props.stone_lantern(out("assets", "environments", "props", "stone_lantern.png"))
    props.umbrella_stand(out("assets", "environments", "props", "umbrella_stand.png"))
    for name in ("bus_stop", "hokora", "laundry_pole", "firewood", "garbage_station", "ac_unit", "chalk_sign"):
        getattr(props, name)(out("assets", "environments", "props", name + ".png"))
    # Milestone 2: interior furniture and Town Square buildings.
    import furniture  # noqa: E402
    import shops  # noqa: E402
    for name in ("store_shelf", "drink_fridge", "checkout_counter", "magazine_rack", "open_chiller",
                 "cardboard_boxes", "mop_bucket", "storage_rack", "back_door", "wall_decor", "bed",
                 "wardrobe", "kitchen_counter", "small_fridge", "low_table", "bookshelf", "crt_tv",
                 "shoe_rack", "rug"):
        getattr(furniture, name)(out("assets", "environments", "furniture", name + ".png"))
    for name, spec in shops.SHOPS.items():
        shops.shopfront(out("assets", "environments", "buildings", name + ".png"), **spec)
    shops.fountain(out("assets", "environments", "props", "fountain.png"))
    shops.town_clock(out("assets", "environments", "props", "town_clock.png"))
    # World map Stage A: Dahl Woodworks, homes, Market Street fronts, workshop furniture.
    import districts  # noqa: E402
    districts.build(out)
    # Milestone 3: products, stock fixtures, delivery boxes.
    import products  # noqa: E402
    products.product_icons(out("assets", "items", "product_icons.png"))
    products.product_minis(out("assets", "items", "product_minis.png"))
    for name in ("stock_shelf", "stock_fridge", "fresh_chiller", "delivery_box", "carry_crate", "order_terminal",
                 "candy_display", "display_rack", "stock_shelf_side", "display_rack_side",
                 "tier_shelf_small", "tier_shelf_medium", "tier_shelf_large", "flatpack_box", "open_sign"):
        getattr(products, name)(out("assets", "store", name + ".png"))
    font.export_bmfont(out("assets", "ui", "fonts", "hanamori_pixel.png"), out("assets", "ui", "fonts", "hanamori_pixel.fnt"))
    ui.panels(os.path.dirname(out("assets", "ui", "panel.png")))
    ui.prompt_key(out("assets", "ui", "prompt_key_e.png"))
    ui.next_arrow(out("assets", "ui", "next_arrow.png"))
    ui.logo(out("assets", "ui", "logo.png"))
    trees_sheet = Canvas(48 * 7, 64)
    from PIL import Image
    trees_sheet.img = Image.open(out("assets", "environments", "props", "trees.png")).convert("RGBA")
    trees_sheet.px = trees_sheet.img.load()
    ui.menu_background(out("assets", "ui", "menu_background.png"), store, cottage, trees_sheet)
    ui.icon(out("icon.png"), store)
    print("Art generated.")


if __name__ == "__main__":
    main()
