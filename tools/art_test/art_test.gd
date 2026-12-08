extends Node2D
## Visual test area for the detailed, dimensional art direction (CLAUDE.md section 18).
## One detailed shop, a tree, a street lamp, a bench, grass with a stone path, and the
## player standing beside the shop. The ground is a real TileMapLayer and the objects are
## y-sorted sprites with their origin on their base, as in the game's maps.
##
## Run:      godot --path . res://tools/art_test/art_test.tscn      (D toggles dusk)
## Capture:  godot --path . res://tools/art_test/art_test.tscn -- --capture=C:/some/folder

const ART := "res://assets/art_test/"
const SIZE := Vector2i(40, 23)
const DUSK := Color(0.56, 0.5, 0.74)

var _dusk := false
var _glows: Array[Sprite2D] = []
var _modulate: CanvasModulate


func _ready() -> void:
	_build_ground()
	var things := Node2D.new()
	things.y_sort_enabled = true
	add_child(things)
	_sprite(things, "bakery.png", Vector2(304, 236), Vector2(-92, -186), "bakery_glow.png")
	_sprite(things, "tree.png", Vector2(168, 238), Vector2(-47, -116))
	_sprite(things, "street_lamp.png", Vector2(440, 254), Vector2(-12, -64), "street_lamp_glow.png", Vector2(-30, -64))
	_sprite(things, "bench.png", Vector2(506, 238), Vector2(-22, -27))
	_sprite(things, "cherry_tree.png", Vector2(590, 226), Vector2(-47, -116))
	var player := Sprite2D.new()
	player.texture = load("res://assets/characters/player/player_base.png")
	player.hframes = 6
	player.vframes = 4
	player.centered = false
	player.offset = Vector2(-16, -47)
	player.position = Vector2(396, 240)
	var shadow := Sprite2D.new()
	shadow.texture = load("res://assets/characters/shadow.png")
	shadow.position = Vector2(0, -1)
	shadow.show_behind_parent = true
	player.add_child(shadow)
	things.add_child(player)
	_modulate = CanvasModulate.new()
	_modulate.visible = false
	add_child(_modulate)
	_modulate.color = DUSK
	var camera := Camera2D.new()
	camera.position = Vector2(320, 180)
	add_child(camera)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture="):
			_capture.call_deferred(arg.trim_prefix("--capture="))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and (event as InputEventKey).keycode == KEY_D:
		_set_dusk(not _dusk)


func _set_dusk(value: bool) -> void:
	_dusk = value
	_modulate.visible = value
	for glow in _glows:
		glow.visible = value


func _capture(folder: String) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	for dusk: bool in [false, true]:
		_set_dusk(dusk)
		for i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(folder.path_join("art_test_%s.png" % ("dusk" if dusk else "day")))
	get_tree().quit()


func _sprite(parent: Node, file: String, pos: Vector2, offset: Vector2, glow_file := "", glow_offset := Vector2.INF) -> void:
	var s := Sprite2D.new()
	s.texture = load(ART + file)
	s.centered = false
	s.offset = offset
	s.position = pos
	parent.add_child(s)
	if glow_file != "":
		var g := Sprite2D.new()
		g.texture = load(ART + glow_file)
		g.centered = false
		g.offset = offset if glow_offset == Vector2.INF else glow_offset
		var material := CanvasItemMaterial.new()
		material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		g.material = material
		g.visible = false
		s.add_child(g)
		_glows.append(g)


## Grass everywhere, a stone street along the bottom, and a short path up to the door.
## Path cells pick their edge tile from which neighbours are grass (N=1, E=2, S=4, W=8).
func _build_ground() -> void:
	var source := TileSetAtlasSource.new()
	source.texture = load(ART + "ground.png")
	source.texture_region_size = Vector2i(16, 16)
	for y in 4:
		for x in 16:
			source.create_tile(Vector2i(x, y))
	var tileset := TileSet.new()
	tileset.tile_size = Vector2i(16, 16)
	tileset.add_source(source, 0)
	var layer := TileMapLayer.new()
	layer.tile_set = tileset
	add_child(layer)
	for y in SIZE.y:
		for x in SIZE.x:
			var h := absi(x * 73856093 ^ y * 19349663) % 40
			if _is_path(x, y):
				var mask := (0 if _is_path(x, y - 1) else 1) | (0 if _is_path(x + 1, y) else 2) \
					| (0 if _is_path(x, y + 1) else 4) | (0 if _is_path(x - 1, y) else 8)
				layer.set_cell(Vector2i(x, y), 0, Vector2i(mask, 1 + h % 3))
			else:
				var variant := 0 if h < 28 else 1 if h < 38 else 2 if h < 39 else 3
				layer.set_cell(Vector2i(x, y), 0, Vector2i(variant, 0))


func _is_path(x: int, y: int) -> bool:
	if x < 0 or x >= SIZE.x or y < 0 or y >= SIZE.y:
		return y >= 17 and y <= 19
	return (y >= 17 and y <= 19) or (x >= 18 and x <= 19 and y >= 15 and y < 17)
