class_name DailyReport
extends Control
## The end-of-day report (Milestone 4), shown when the store is closed with the
## Open/Close sign: customers served, items sold, takings, profit, who left unserved,
## the best seller, how people paid, reputation and business funds. E, Enter, Esc or the
## button closes it. Built in code in the charcoal panel style (UiStyle).

signal closed

const ROWS_WIDTH := 220

var report: Dictionary = {}
var _title: Label
var _rows: GridContainer
var _done: Button


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(UiStyle.BORDER, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiStyle.panel_box())
	centre.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	_title = Label.new()
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_color_override("font_color", UiStyle.ACCENT)
	box.add_child(_title)
	_rows = GridContainer.new()
	_rows.columns = 2
	_rows.custom_minimum_size.x = ROWS_WIDTH
	_rows.add_theme_constant_override("h_separation", 12)
	_rows.add_theme_constant_override("v_separation", 1)
	box.add_child(_rows)
	_done = Button.new()
	_done.text = "Done"
	_done.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_done.pressed.connect(close)
	box.add_child(_done)
	hide()


func is_open() -> bool:
	return visible


func open(new_report: Dictionary) -> void:
	report = new_report
	_title.text = "Day %d at Corner Stop" % int(report.get("day", 1))
	for child in _rows.get_children():
		child.queue_free()
	for row in get_rows(report):
		_add_row(row[0], row[1], row[2] if row.size() > 2 else UiStyle.TEXT)
	show()
	_done.grab_focus()


func close() -> void:
	if not visible:
		return
	hide()
	closed.emit()


## The report's lines as [label, value, colour], so tests can read them.
static func get_rows(r: Dictionary) -> Array:
	var rows: Array = []
	rows.append(["Customers served", str(int(r.get("sales", 0)))])
	rows.append(["Items sold", str(int(r.get("items", 0)))])
	rows.append(["Takings", Money.format(int(r.get("revenue", 0)))])
	rows.append(["Cost of goods", Money.format(int(r.get("cost_of_goods", 0)))])
	var profit := EconomyManager.profit(r)
	rows.append(["Profit", Money.format(profit), UiStyle.GOOD if profit > 0 else UiStyle.TEXT])
	rows.append(["Left without buying", str(int(r.get("walkouts", 0)))])
	var best := EconomyManager.best_seller(r)
	rows.append(["Best seller", ProductDatabase.get_product_name(best) if best != "" else "-"])
	var methods: Dictionary = r.get("by_method", {})
	for m: String in ["cash", "card", "phone"]:
		if methods.has(m):
			rows.append(["Paid by %s" % m, Money.format(int(methods[m]))])
	rows.append(["Reputation", "%d / %d" % [int(r.get("reputation", 0)), EconomyManager.max_reputation()]])
	rows.append(["Business funds", Money.format(int(r.get("business_funds", 0)))])
	return rows


func _add_row(label: String, value: String, colour: Color) -> void:
	var l := Label.new()
	l.text = label
	l.add_theme_color_override("font_color", UiStyle.MUTED)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows.add_child(l)
	var v := Label.new()
	v.text = value
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.add_theme_color_override("font_color", colour)
	_rows.add_child(v)


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("interact") or event.is_action_pressed("pause") or event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		close()
