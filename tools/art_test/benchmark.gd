extends Node2D
## Visual quality benchmark (CLAUDE.md section 18, user direction 2026-12-07): a playable
## slice of Central Town drawn to match references/hanamori_master_reference.png. It has
## Corner Stop's exterior beside a two-storey bakery, a corner of the town square with the
## fountain, a road with curbs and a crosswalk, trees, lamps, benches and flowers,
## townsfolk walking about, and Corner Stop's interior behind a working door.
##
## It uses the real Player scene, real collisions and a TileMapLayer ground. Nothing here is
## wired into the game yet: once the user approves the look, the town is rebuilt with it.
##
## Run:      godot --path . res://tools/art_test/benchmark.tscn     (arrows walk, D dusk)
## Capture:  godot --path . res://tools/art_test/benchmark.tscn -- --capture=C:/some/folder

const ART := "res://assets/art_test/"
const OUT_SIZE := Vector2i(48, 32)
const IN_ORIGIN := Vector2(1000, 0)
const IN_SIZE := Vector2i(40, 22)
const DUSK := Color(0.6, 0.52, 0.74)
const OUTSIDE_DOOR := Vector2(560, 206)
const OUTSIDE_SPAWN := Vector2(560, 226)
const INSIDE_SPAWN := Vector2(1320, 318)
const PLAYER_SCENE := preload("res://scenes/player/player.tscn")

# Tile atlas coordinates in bm_ground.png.
const GRASS := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0)]
const BED := [Vector2i(4, 0), Vector2i(5, 0)]
const PAVE := [Vector2i(6, 0), Vector2i(7, 0), Vector2i(8, 0)]
const ROAD_PLAIN := Vector2i(0, 1)
const ROAD_DASH := Vector2i(1, 1)
const CURB_TOP := Vector2i(2, 1)
const CURB_BOTTOM := Vector2i(3, 1)
const CROSSWALK := Vector2i(4, 1)
const FLOOR := [Vector2i(0, 2), Vector2i(1, 2)]
const WALL_CAP := Vector2i(2, 2)
const WALL_STONE := Vector2i(3, 2)
const WAINSCOT := Vector2i(4, 2)
const TERRACE := Vector2i(5, 2)
const STEPS := Vector2i(6, 2)
const TERRACE_LOW := Vector2i(7, 2)
const STEPS_LOW := Vector2i(8, 2)
const SKY_ROWS := 4   # grass above the map top, so tall roofs are not cut off

# Each sprite: base row and the x of its anchor in the image, and its solid footprint
# relative to the anchor point (x, y, w, h), or an empty array for none.
const PROPS := {
	"bm_corner_stop.png": [206, 110, [-96, -30, 192, 30]],
	"bakery.png": [186, 92, [-80, -30, 166, 30]],
	"tree.png": [116, 47, [-7, -6, 14, 6]],
	"cherry_tree.png": [116, 47, [-7, -6, 14, 6]],
	"street_lamp.png": [64, 12, [-3, -4, 7, 4]],
	"bench.png": [27, 22, [-20, -9, 41, 9]],
	"bm_fountain.png": [60, 37, [-32, -26, 64, 24]],
	"bm_planter.png": [22, 17, [-15, -9, 32, 9]],
	"bm_bush.png": [23, 15, [-11, -7, 22, 7]],
	"bm_fence.png": [19, 0, [0, -5, 32, 5]],
	"bm_shelf.png": [42, 26, [-24, -16, 48, 16]],
	"bm_fridge.png": [56, 17, [-16, -14, 32, 14]],
	"bm_counter.png": [41, 40, [-38, -24, 76, 24]],
	"bm_fruit_crate.png": [26, 20, [-18, -12, 36, 12]],
	"bm_plant.png": [31, 11, [-6, -5, 12, 5]],
}
const GLOWS := {
	"bm_corner_stop.png": ["bm_corner_stop_glow.png", Vector2.INF],
	"bakery.png": ["bakery_glow.png", Vector2.INF],
	"street_lamp.png": ["street_lamp_glow.png", Vector2(-30, -64)],
	"bm_fridge.png": ["bm_fridge_glow.png", Vector2.INF],
}

var player: Player
var inside := false
var _dusk := false
var _glows: Array[Sprite2D] = []
var _modulate: CanvasModulate
var _things: Node2D
var _walkers: Array[Dictionary] = []
var _door_cooldown := 0.0


func _ready() -> void:
	RenderingServer.set_default_clear_color(Color("1e1620"))
	_build_ground()
	_things = Node2D.new()
	_things.y_sort_enabled = true
	add_child(_things)
	_dress_outside()
	_dress_inside()
	_bounds()
	player = PLAYER_SCENE.instantiate()
	player.position = Vector2(420, 232)
	_things.add_child(player)
	_set_camera_area(false)
	_door(OUTSIDE_DOOR, Vector2(28, 8), true)
	_door(IN_ORIGIN + Vector2(320, 348), Vector2(32, 8), false)
	_modulate = CanvasModulate.new()
	_modulate.color = DUSK
	_modulate.visible = false
	add_child(_modulate)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture="):
			_capture.call_deferred(arg.trim_prefix("--capture="))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and (event as InputEventKey).keycode == KEY_D:
		_set_dusk(not _dusk)


func _process(delta: float) -> void:
	_door_cooldown = maxf(0.0, _door_cooldown - delta)
	for w in _walkers:
		_step_walker(w, delta)


# ------------------------------------------------------------------------- ground
func _build_ground() -> void:
	var source := TileSetAtlasSource.new()
	source.texture = load(ART + "bm_ground.png")
	source.texture_region_size = Vector2i(16, 16)
	for y in 3:
		for x in 10:
			source.create_tile(Vector2i(x, y))
	var tileset := TileSet.new()
	tileset.tile_size = Vector2i(16, 16)
	tileset.add_source(source, 0)
	var layer := TileMapLayer.new()
	layer.tile_set = tileset
	add_child(layer)
	for y in range(-SKY_ROWS, OUT_SIZE.y):
		for x in OUT_SIZE.x:
			layer.set_cell(Vector2i(x, y), 0, _outside_tile(x, y))
	var o := Vector2i(IN_ORIGIN / 16.0)
	for y in IN_SIZE.y:
		for x in IN_SIZE.x:
			layer.set_cell(o + Vector2i(x, y), 0, _inside_tile(x, y))


func _hash(x: int, y: int) -> int:
	return absi((x * 73856093) ^ (y * 19349663)) % 97


func _outside_tile(x: int, y: int) -> Vector2i:
	var h := _hash(x, y)
	if y == 22:
		return CURB_TOP
	if y == 25:
		return CURB_BOTTOM
	if y == 23 or y == 24:
		if x >= 21 and x <= 23:
			return CROSSWALK
		return ROAD_DASH if y == 23 and x % 2 == 0 else ROAD_PLAIN
	# the square is a raised terrace: its south edge is a stone wall with steps down
	if y == 20 and x >= 2 and x <= 45:
		return STEPS if x >= 20 and x <= 24 else TERRACE
	if y == 21 and x >= 2 and x <= 45:
		return STEPS_LOW if x >= 20 and x <= 24 else TERRACE_LOW
	var plaza := y >= 12 and y <= 19 and x >= 3 and x <= 44
	var walk := (y == 26 or y == 27) or (y >= 28 and x >= 21 and x <= 23)
	if plaza or walk:
		return PAVE[h % 3]
	if (y == 11 and x >= 3 and x <= 44) or (y >= 12 and y <= 19 and (x == 2 or x == 45)):
		return BED[h % 2]
	if y == 28 and (x < 20 or x > 24):
		return BED[h % 2]
	return GRASS[0] if h < 64 else GRASS[1] if h < 88 else GRASS[2] if h < 94 else GRASS[3]


func _inside_tile(x: int, y: int) -> Vector2i:
	var door := y == IN_SIZE.y - 1 and (x == 19 or x == 20)
	if door:
		return FLOOR[1]
	if x == 0 or x == IN_SIZE.x - 1 or y == 0 or y == IN_SIZE.y - 1:
		return WALL_CAP
	if y <= 2:
		return WALL_STONE
	if y == 3:
		return WAINSCOT
	return FLOOR[(x + y) % 2]


# ------------------------------------------------------------------------- dressing
func _dress_outside() -> void:
	# Trees behind the shops, one tight canopy like the reference, and the sides.
	for t: Array in [
		[24, 120, "tree"], [70, 104, "tree"], [262, 132, "cherry_tree"], [312, 116, "tree"],
		[366, 140, "tree"], [420, 120, "tree"], [712, 112, "tree"], [756, 140, "cherry_tree"],
		[30, 250, "cherry_tree"], [742, 262, "tree"], [26, 352, "tree"], [744, 360, "tree"],
		[80, 500, "tree"], [190, 488, "cherry_tree"], [560, 500, "tree"], [690, 486, "tree"],
	]:
		_prop(_things, str(t[2]) + ".png", Vector2(t[0], t[1]))
	_prop(_things, "bakery.png", Vector2(150, 200))
	_prop(_things, "bm_corner_stop.png", Vector2(560, 200))
	# The corner of the town square: fountain, benches, lamps, planters and bushes.
	_prop(_things, "bm_fountain.png", Vector2(352, 296))
	for p: Vector2 in [Vector2(290, 252), Vector2(414, 252), Vector2(270, 310), Vector2(434, 310),
			Vector2(668, 236), Vector2(110, 236)]:
		_prop(_things, "street_lamp.png", p)
	for p: Vector2 in [Vector2(352, 236), Vector2(220, 302), Vector2(484, 302)]:
		_prop(_things, "bench.png", p)
	for p: Vector2 in [Vector2(480, 222), Vector2(640, 222), Vector2(62, 222), Vector2(240, 222)]:
		_prop(_things, "bm_planter.png", p)
	for p: Vector2 in [Vector2(270, 196), Vector2(440, 198), Vector2(700, 198), Vector2(42, 300),
			Vector2(728, 316), Vector2(330, 470), Vector2(410, 476)]:
		_prop(_things, "bm_bush.png", p)
	# A low fence along the far side of the road, with a gap for the footpath.
	for x in range(8, 320, 32):
		_prop(_things, "bm_fence.png", Vector2(x, 462))
	for x in range(400, 760, 32):
		_prop(_things, "bm_fence.png", Vector2(x, 462))
	# Townsfolk going about their day.
	_walker(5, Vector2(180, 290), Vector2(250, 290))
	_walker(6, Vector2(500, 270), Vector2(500, 330))
	_walker(7, Vector2(620, 268), Vector2(700, 268))
	_walker(8, Vector2(402, 312), Vector2(402, 290))
	_walker(1, Vector2(300, 440), Vector2(120, 440))
	_walker(3, Vector2(560, 440), Vector2(700, 440))


func _dress_inside() -> void:
	var o := IN_ORIGIN
	_flat("bm_rug.png", o + Vector2(296, 312))
	_flat("bm_clock.png", o + Vector2(312, 14))
	for x in [212, 400]:
		_flat("bm_poster.png", o + Vector2(x, 18))
	for x in [40, 94, 148]:
		_prop(_things, "bm_shelf.png", o + Vector2(x, 82))
	for x in [470, 506, 542, 578, 614]:
		_prop(_things, "bm_fridge.png", o + Vector2(x, 76))
	_prop(_things, "bm_counter.png", o + Vector2(320, 150))
	_person(2, o + Vector2(324, 128), 0)
	for y in [212, 282]:
		for x in [72, 126, 180, 460, 514, 568]:
			_prop(_things, "bm_shelf.png", o + Vector2(x, y))
	_prop(_things, "bm_fruit_crate.png", o + Vector2(250, 326))
	_prop(_things, "bm_fruit_crate.png", o + Vector2(392, 326))
	for p: Vector2 in [Vector2(28, 330), Vector2(612, 330), Vector2(258, 150), Vector2(382, 150)]:
		_prop(_things, "bm_plant.png", o + p)
	_person(3, o + Vector2(150, 238), 1)
	_person(4, o + Vector2(540, 102), 1)


func _prop(parent: Node, file: String, pos: Vector2) -> Sprite2D:
	var info: Array = PROPS[file]
	var s := Sprite2D.new()
	s.texture = load(ART + file)
	s.centered = false
	s.offset = Vector2(-float(info[1]), -float(info[0]))
	s.position = pos
	parent.add_child(s)
	var r: Array = info[2]
	if not r.is_empty():
		_solid(Rect2(pos + Vector2(r[0], r[1]), Vector2(r[2], r[3])))
	if GLOWS.has(file):
		var g := Sprite2D.new()
		g.texture = load(ART + str(GLOWS[file][0]))
		g.centered = false
		var go: Vector2 = GLOWS[file][1]
		g.offset = s.offset if go == Vector2.INF else go
		var material := CanvasItemMaterial.new()
		material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		g.material = material
		g.visible = file == "bm_fridge.png"
		s.add_child(g)
		if file != "bm_fridge.png":
			_glows.append(g)
	return s


## Wall pictures and the rug: drawn flat, under everything that stands up.
func _flat(file: String, pos: Vector2) -> void:
	var s := Sprite2D.new()
	s.texture = load(ART + file)
	s.centered = false
	s.position = pos
	s.z_index = -1 if file == "bm_rug.png" else 0
	add_child(s)


func _solid(r: Rect2) -> void:
	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = r.size
	shape.shape = rect
	shape.position = r.get_center()
	body.add_child(shape)
	add_child(body)


func _bounds() -> void:
	var w := OUT_SIZE.x * 16.0
	var h := OUT_SIZE.y * 16.0
	for r: Rect2 in [Rect2(-16, 0, 16, h), Rect2(w, 0, 16, h), Rect2(0, -16, w, 16), Rect2(0, h, w, 16)]:
		_solid(r)
	var o := IN_ORIGIN
	var iw := IN_SIZE.x * 16.0
	var ih := IN_SIZE.y * 16.0
	_solid(Rect2(Vector2(32, 20 * 16 + 4), Vector2(18 * 16, 26)))       # terrace wall, west of the steps
	_solid(Rect2(Vector2(25 * 16, 20 * 16 + 4), Vector2(21 * 16, 26)))  # and east of them
	_solid(Rect2(o, Vector2(iw, 64)))                                  # back wall
	_solid(Rect2(o, Vector2(16, ih)))
	_solid(Rect2(o + Vector2(iw - 16, 0), Vector2(16, ih)))
	_solid(Rect2(o + Vector2(0, ih - 16), Vector2(304, 16)))
	_solid(Rect2(o + Vector2(336, ih - 16), Vector2(iw - 336, 16)))
	_solid(Rect2(o + Vector2(304, ih + 4), Vector2(32, 16)))           # beyond the door


# ------------------------------------------------------------------------- doors and camera
func _door(pos: Vector2, size: Vector2, to_inside: bool) -> void:
	var area := Area2D.new()
	area.collision_mask = 2
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	area.add_child(shape)
	area.position = pos
	add_child(area)
	area.body_entered.connect(func(body: Node2D) -> void:
		if body == player and _door_cooldown <= 0.0:
			_go(to_inside))


func _go(to_inside: bool) -> void:
	_door_cooldown = 0.4
	inside = to_inside
	player.position = INSIDE_SPAWN if to_inside else OUTSIDE_SPAWN
	player.set_facing("up" if to_inside else "down")
	_set_camera_area(to_inside)


func _set_camera_area(to_inside: bool) -> void:
	var cam := player.camera
	if to_inside:
		var c := IN_ORIGIN + Vector2(IN_SIZE) * 8.0
		cam.limit_left = int(c.x - 320)
		cam.limit_right = int(c.x + 320)
		cam.limit_top = int(c.y - 180)
		cam.limit_bottom = int(c.y + 180)
	else:
		cam.limit_left = 0
		cam.limit_top = -SKY_ROWS * 16
		cam.limit_right = OUT_SIZE.x * 16
		cam.limit_bottom = OUT_SIZE.y * 16
	cam.reset_smoothing.call_deferred()


# ------------------------------------------------------------------------- townsfolk
## look: 1-4 are the customer sheets, 5-8 the townsfolk sheets (user request 2026-12-07).
func _person(look: int, pos: Vector2, row: int) -> Sprite2D:
	var s := Sprite2D.new()
	if look <= 4:
		s.texture = load("res://assets/characters/customers/customer_%d.png" % look)
	else:
		s.texture = load("res://assets/characters/npcs/townsfolk_%d.png" % (look - 4))
	s.hframes = 6
	s.vframes = 4
	s.offset = Vector2(0, -22)
	s.frame = row * 6
	s.position = pos
	var shadow := Sprite2D.new()
	shadow.texture = load("res://assets/characters/shadow.png")
	shadow.position = Vector2(0, -1)
	shadow.show_behind_parent = true
	s.add_child(shadow)
	_things.add_child(s)
	return s


func _walker(look: int, a: Vector2, b: Vector2) -> void:
	var s := _person(look, a, 0)
	_walkers.append({"sprite": s, "a": a, "b": b, "to_b": true, "t": 0.0, "wait": 0.0})


func _step_walker(w: Dictionary, delta: float) -> void:
	var s: Sprite2D = w["sprite"]
	w["t"] = float(w["t"]) + delta
	var goal: Vector2 = w["b"] if w["to_b"] else w["a"]
	var d := goal - s.position
	var row := 0 if d.y > 0 else 1
	if absf(d.x) > absf(d.y):
		row = 3 if d.x > 0 else 2
	if float(w["wait"]) > 0.0:
		w["wait"] = float(w["wait"]) - delta
		s.frame = (s.frame / 6) * 6 + int(float(w["t"]) * 1.5) % 2
		return
	if d.length() < 1.0:
		w["to_b"] = not w["to_b"]
		w["wait"] = 1.5
		return
	s.position += d.normalized() * minf(30.0 * delta, d.length())
	s.frame = row * 6 + 2 + int(float(w["t"]) * 8.0) % 4


# ------------------------------------------------------------------------- dusk and capture
func _set_dusk(value: bool) -> void:
	_dusk = value
	_modulate.visible = value
	for g in _glows:
		g.visible = value


func _shot(folder: String, name: String) -> void:
	for i in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(folder.path_join("benchmark_%s.png" % name))


func _walk(action: StringName, seconds: float) -> void:
	Input.action_press(action)
	await get_tree().create_timer(seconds).timeout
	Input.action_release(action)


func _capture(folder: String) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	await _walk(&"move_right", 0.5)
	player.camera.offset = Vector2(0, -36)       # frame the roofs as well as the square
	await _shot(folder, "day")
	_set_dusk(true)
	await _shot(folder, "dusk")
	_set_dusk(false)
	player.camera.offset = Vector2.ZERO
	# Walk to the door and in, to show the door works.
	player.position = OUTSIDE_SPAWN + Vector2(0, 10)
	player.camera.reset_smoothing()
	await _walk(&"move_up", 0.6)
	print("inside after walking into the door: ", inside)
	await _walk(&"move_up", 0.3)
	await _shot(folder, "inside")
	player.position = Vector2(352, 380)
	_set_camera_area(false)
	inside = false
	await _walk(&"move_down", 0.4)
	await _shot(folder, "road")
	get_tree().quit()
