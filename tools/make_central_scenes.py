"""Writes the Central Town building and prop scenes (art from tools/art/central.py).

Corner Stop's and the cottage's scenes keep their node names (Door, Window) and their
door lines, so map props, saves and tests that use them still work.

Run from the project folder:  python tools/make_central_scenes.py
"""
import os

from make_district_scenes import scene, ROOT

T = "res://assets/environments/town/"
S = "scenes/objects/town/"


def look(name, messages, pos, size, prompt="Look", poff=-40):
    return (name, "look", prompt, pos, size, messages, poff)


def door_scene(path, root, texture, offset, body, door_pos, door_size, prompt_off, first_time, seen_flag, extra=""):
    text = f"""[gd_scene format=3]

[ext_resource type="Texture2D" path="{texture}" id="1_tex"]
[ext_resource type="Script" path="res://scripts/objects/interactable.gd" id="3_interact"]
[ext_resource type="Script" path="res://scripts/objects/map_door.gd" id="4_door"]

[sub_resource type="RectangleShape2D" id="RectangleShape2D_body"]
size = Vector2({body[0]}, {body[1]})

[sub_resource type="RectangleShape2D" id="RectangleShape2D_i0"]
size = Vector2({door_size[0]}, {door_size[1]})

[sub_resource type="RectangleShape2D" id="RectangleShape2D_i1"]
size = Vector2(70, 8)

[node name="{root}" type="StaticBody2D"]
collision_layer = 1
collision_mask = 0

[node name="Sprite" type="Sprite2D" parent="."]
texture = ExtResource("1_tex")
centered = false
offset = Vector2({offset[0]}, {offset[1]})

[node name="Collision" type="CollisionShape2D" parent="."]
position = Vector2({body[2]}, {body[3]})
shape = SubResource("RectangleShape2D_body")

[node name="Door" type="Area2D" parent="."]
position = Vector2({door_pos[0]}, {door_pos[1]})
collision_layer = 4
collision_mask = 0
monitoring = false
script = ExtResource("4_door")
prompt_text = "Enter"
first_time_messages = PackedStringArray({", ".join('"%s"' % m.replace('"', '\\"') for m in first_time)})
seen_flag = "{seen_flag}"
prompt_offset = Vector2(0, {prompt_off})

[node name="Shape" type="CollisionShape2D" parent="Door"]
shape = SubResource("RectangleShape2D_i0")
{extra}"""
    with open(os.path.join(ROOT, path), "w", newline="\n", encoding="utf-8") as f:
        f.write(text)


def main():
    os.makedirs(os.path.join(ROOT, S), exist_ok=True)
    door_scene("scenes/objects/buildings/corner_stop_exterior.tscn", "CornerStopExterior", T + "corner_stop.png",
               (-110, -206), (196, 150, 0, -75), (0, -3), (44, 8), -64,
               ["Someone taped a note to the glass: \"CLOSED FOR RENOVATION. The new owner arrives soon!\"",
                "...The new owner. That's you.",
                "The automatic doors are switched off. You slide them open by hand."], "entered_corner_stop",
               extra="""
[node name="Window" type="Area2D" parent="."]
position = Vector2(-60, -3)
collision_layer = 4
collision_mask = 0
monitoring = false
script = ExtResource("3_interact")
prompt_text = "Look"
messages = PackedStringArray("Through the glass: long shelves, a register under a dust sheet, and one very faded onigiri poster.", "Every corner of this place is waiting for a second chance.")
prompt_offset = Vector2(0, -64)

[node name="Shape" type="CollisionShape2D" parent="Window"]
shape = SubResource("RectangleShape2D_i1")
""")
    door_scene("scenes/objects/buildings/player_cottage.tscn", "PlayerCottage", T + "cottage.png",
               (-82, -164), (140, 110, 0, -55), (0, -3), (30, 8), -56,
               ["Your new home. The lock sticks a little, but the key turns."], "entered_cottage")
    scene(S + "town_hall.tscn", "TownHall", T + "town_hall.png", (-156, -248), (284, 160, 0, -80),
          [look("Door", ["Hanamori Town Hall. The notice on the door says the mayor's office opens on weekdays.",
                         "The clock above you ticks loudly enough to hear from the steps."], (0, 2), (40, 10), "Look", -70)])
    scene(S + "big_tree.tscn", "BigTree", T + "big_trees.png", (-47, -116), (14, 6, 0, -3), hframes=2, variant=True)
    scene(S + "lamp_post.tscn", "LampPost", T + "lamp_post.png", (-12, -64), (7, 4, 0, -2))
    scene(S + "park_bench.tscn", "ParkBench", T + "park_bench.png", (-22, -27), (40, 9, 0, -5),
          [look("Interactable", ["A sun-warmed wooden bench. Someone carved a tiny cat into the armrest."], (0, 2), (44, 16), "Look", -30)])
    scene(S + "fountain.tscn", "Fountain", T + "fountain.png", (-37, -60), (64, 24, 0, -14),
          [look("Interactable", ["Coins glint at the bottom of the fountain.", "People in Hanamori make their wishes here."],
                (0, 2), (70, 30), "Look", -64)])
    scene(S + "planter.tscn", "Planter", T + "planter.png", (-17, -22), (32, 9, 0, -5))
    scene(S + "flower_bush.tscn", "FlowerBush", T + "flower_bush.png", (-15, -23), (22, 7, 0, -4))


if __name__ == "__main__":
    main()
    print("Central Town scenes written.")
