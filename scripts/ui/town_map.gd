class_name TownMap
extends Control
## The town map (M, user request 2026-12-07): the whole of Hanamori laid out like the
## user's town map picture, with a blinking marker where the player is. Districts not
## built yet are shown dimmed with dotted roads toward them. Everything comes from
## world.json's "overview", so new districts appear without code changes.
## M, Esc or E closes it.

signal closed

const LAND := Color("5b7a3e")
const LAND_DK := Color("4a6634")
const SEA := Color("3f6f96")
const SEA_LT := Color("5d8db2")
const SAND := Color("d8c08a")
const ROAD := Color("cdb48a")
const ROAD_DK := Color("8a7458")
const BUILT := Color("c9a87c")
const BUILT_DK := Color("6e5238")
const CLOSED := Color(0.1, 0.09, 0.12, 0.55)
const KIND_COLOURS := {"shop": Color("f0a050"), "home": Color("f2e6cc"), "public": Color("9fd27f")}

var map_id := ""
var player_pos := Vector2.ZERO
var _canvas: Control
var _title: Label
var _place: Label
var _blink := 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(UiStyle.BORDER, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiStyle.panel_box())
	centre.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	panel.add_child(box)
	var head := HBoxContainer.new()
	box.add_child(head)
	_title = Label.new()
	_title.text = "Hanamori"
	_title.add_theme_color_override("font_color", UiStyle.ACCENT)
	head.add_child(_title)
	_place = Label.new()
	_place.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_place.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	head.add_child(_place)
	_canvas = Control.new()
	_canvas.custom_minimum_size = Vector2(540, 290)
	_canvas.draw.connect(_draw_map)
	box.add_child(_canvas)
	var hint := Label.new()
	hint.text = "M  close"
	hint.add_theme_color_override("font_color", UiStyle.MUTED)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	box.add_child(hint)
	hide()


func is_open() -> bool:
	return visible


func open(current_map: String, position_in_map: Vector2) -> void:
	map_id = current_map
	player_pos = position_in_map
	_place.text = "You are in: " + get_place_name(map_id)
	_blink = 0.0
	show()
	_canvas.queue_redraw()


func close() -> void:
	if not visible:
		return
	hide()
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("town_map") or event.is_action_pressed("pause") or event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		close()


func _process(delta: float) -> void:
	if visible:
		_blink += delta
		_canvas.queue_redraw()


## The player's spot on the town map, in overview units (INF if this map isn't on it).
func get_marker() -> Vector2:
	return WorldMap.to_overview(map_id, player_pos)


## "Market Street (Market Street district)" style name for the header.
static func get_place_name(id: String) -> String:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(MapRegistry.REGISTRY_PATH))
	var name := id
	if parsed is Dictionary:
		name = str(parsed["maps"].get(id, {}).get("display_name", id)).trim_prefix("Hanamori - ")
	var district := WorldMap.get_district_of(id)
	var district_name := str(WorldMap.get_districts().get(district, {}).get("name", ""))
	return name if district_name == "" or district_name == name else "%s, %s" % [name, district_name]


func _scale() -> Vector2:
	var size: Array = WorldMap.get_overview().get("size", [120, 68])
	return _canvas.size / Vector2(float(size[0]), float(size[1]))


func _rect(r: Array) -> Rect2:
	var k := _scale()
	return Rect2(Vector2(float(r[0]), float(r[1])) * k, Vector2(float(r[2]), float(r[3])) * k).abs()


func _area_rect(id: String) -> Rect2:
	var ov := WorldMap.get_overview()
	if ov.get("maps", {}).has(id):
		return _rect(ov["maps"][id])
	if ov.get("districts", {}).has(id):
		return _rect(ov["districts"][id])
	return Rect2()


func _draw_map() -> void:
	var ov := WorldMap.get_overview()
	var k := _scale()
	var full := Rect2(Vector2.ZERO, _canvas.size)
	# Land, a sprinkle of trees, the sea and the beach to the east.
	_canvas.draw_rect(full, LAND)
	for i in 160:
		var p := Vector2(float((i * 97) % 1000) / 1000.0, float((i * 61 + 17) % 1000) / 1000.0) * _canvas.size
		_canvas.draw_rect(Rect2(p.floor(), Vector2(3, 3)), LAND_DK)
	var sea_x := float(ov.get("sea_from_x", 100)) * k.x
	_canvas.draw_rect(Rect2(sea_x - 6, 0, 6, _canvas.size.y), SAND)
	_canvas.draw_rect(Rect2(sea_x, 0, _canvas.size.x - sea_x, _canvas.size.y), SEA)
	for i in 14:
		var y := 10.0 + i * 20.0
		_canvas.draw_line(Vector2(sea_x + 8 + (i % 3) * 9, y), Vector2(sea_x + 18 + (i % 3) * 9, y), SEA_LT, 1.0)
	# Roads between the places they join: solid when open, dashed when locked,
	# dotted toward districts that aren't built yet.
	var drawn := {}
	for c: Dictionary in WorldMap.get_connections():
		var a := _area_rect(str(c["from"]))
		var b := _area_rect(str(c["to"]))
		var key := [str(c["from"]), str(c["to"])]
		key.sort()
		if a.size == Vector2.ZERO or b.size == Vector2.ZERO or drawn.has(str(key)):
			continue
		drawn[str(key)] = true
		if WorldMap.is_locked(str(c.get("lock", ""))):
			_canvas.draw_dashed_line(a.get_center(), b.get_center(), ROAD_DK, 2.0, 4.0)
		else:
			_canvas.draw_line(a.get_center(), b.get_center(), ROAD_DK, 6.0)
			_canvas.draw_line(a.get_center(), b.get_center(), ROAD, 4.0)
	for pair: Array in ov.get("closed_roads", []):
		_canvas.draw_dashed_line(_area_rect(str(pair[0])).get_center(), _area_rect(str(pair[1])).get_center(), ROAD_DK, 2.0, 2.0)
	var font := UiStyle.font()
	# Districts still to come.
	var districts := WorldMap.get_districts()
	for id: String in ov.get("districts", {}):
		var r := _rect(ov["districts"][id])
		_canvas.draw_rect(r, CLOSED)
		_canvas.draw_rect(r, ROAD_DK, false, 1.0)
		_label(font, r, str(districts.get(id, {}).get("name", id)), UiStyle.MUTED)
	# Built maps, the current one ringed in pink, with dots for shops, homes and public places.
	for id: String in ov.get("maps", {}):
		var r := _rect(ov["maps"][id])
		_canvas.draw_rect(r.grow(1), BUILT_DK)
		_canvas.draw_rect(r, BUILT)
		_canvas.draw_rect(r.grow(-2), BUILT.lightened(0.12), false, 1.0)
		_label(font, r, get_place_name(id).get_slice(",", 0), UiStyle.BORDER)
	for loc_id: String in WorldMap.get_location_ids():
		var loc := WorldMap.get_location(loc_id)
		var at := WorldMap.to_overview(str(loc["map"]), WorldMap.get_spawn_point(str(loc["map"]), str(loc["marker"])))
		if at != Vector2.INF and ov.get("maps", {}).has(str(loc["map"])):
			_canvas.draw_rect(Rect2((at * k - Vector2(2, 2)).floor(), Vector2(4, 4)), BUILT_DK)
			_canvas.draw_rect(Rect2((at * k - Vector2(1, 1)).floor(), Vector2(2, 2)), KIND_COLOURS.get(str(loc.get("kind", "")), UiStyle.TEXT))
	var current := _area_rect(map_id)
	var inside: Array = ov.get("inside", {}).get(map_id, [])
	if inside.size() == 2:
		current = _area_rect(str(inside[0]))
	if current.size != Vector2.ZERO:
		_canvas.draw_rect(current.grow(2), UiStyle.ACCENT, false, 2.0)
	# The player: a blinking pink marker with a dark rim.
	var marker := get_marker()
	if marker != Vector2.INF:
		var p := (marker * k).floor()
		var big := fmod(_blink, 1.0) < 0.6
		_canvas.draw_rect(Rect2(p - Vector2(4, 4), Vector2(9, 9)), UiStyle.BORDER)
		_canvas.draw_rect(Rect2(p - Vector2(3, 3), Vector2(7, 7)), UiStyle.ACCENT if big else UiStyle.ACCENT_DK)
		_canvas.draw_rect(Rect2(p - Vector2(1, 1), Vector2(3, 3)), UiStyle.TEXT)
		_canvas.draw_string(font, p + Vector2(7, -5), "You", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, UiStyle.TEXT)


func _label(font: Font, r: Rect2, text: String, colour: Color) -> void:
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
	var at := Vector2(r.position.x + (r.size.x - w) / 2.0, r.position.y + 9)
	_canvas.draw_string(font, at.floor(), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, colour)
