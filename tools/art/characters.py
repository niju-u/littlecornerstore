"""Shared character art helpers.

The player's sprite sheet is no longer drawn here. It is imported from the
user-supplied source sheet by import_player_sheet.py. Only the ground shadow
that sits under every character is generated in this module.
"""
from pixel import Canvas
from palette import SHADOW


def build_shadow(path):
    c = Canvas(18, 6)
    c.ellipse(0, 0, 17, 5, SHADOW)
    c.save(path)


# Henrik Dahl's sprite comes from the user's townsfolk samples, like every generic NPC
# (import_customer_sheets.py, NPC_LOOKS). Only his cart is drawn here.


def lumber_cart(path):
    """Henrik's wooden hand cart: planks, a sample shelf and a little sign."""
    W = ("#7c5e48", "#94735a", "#5f4636", "#47342a")   # wood, light, dark, darker
    c = Canvas(48, 36)
    # wheels
    for x in (8, 34):
        c.ellipse(x - 1, 25, x + 7, 33, W[3])
        c.ellipse(x + 1, 27, x + 5, 31, W[2])
        c.set(x + 3, 29, W[1])
    # bed and side boards
    c.rect(2, 20, 44, 7, W[0]); c.hline(2, 20, 44, W[1]); c.hline(2, 26, 44, W[2])
    for x in (2, 15, 31, 45):
        c.vline(x, 20, 7, W[2])
    # handle
    c.rect(44, 18, 4, 2, W[2])
    # planks lying on the cart
    c.rect(4, 15, 26, 5, W[1]); c.hline(4, 15, 26, "#ab8a6c"); c.hline(4, 17, 26, W[0]); c.hline(4, 19, 26, W[2])
    # a small sample shelf standing on it
    c.rect(32, 4, 12, 16, W[2]); c.rect(33, 5, 10, 14, W[0])
    for yy in (9, 14):
        c.hline(33, yy, 10, W[3])
    c.rect(34, 6, 3, 3, "#b56a5a"); c.rect(38, 6, 2, 3, "#d9a55a"); c.rect(34, 11, 4, 3, "#6f8fb0")
    c.rect(39, 15, 3, 3, "#c9a04f")
    # sign board on a post
    c.vline(10, 3, 12, W[3])
    c.rect(4, 3, 14, 7, "#2f6b4f"); c.hline(4, 3, 14, "#3f8a66")
    c.hline(6, 6, 10, "#e9dcc2"); c.hline(7, 8, 8, "#c9b99d")
    c.outline("outline")
    c.save(path)
