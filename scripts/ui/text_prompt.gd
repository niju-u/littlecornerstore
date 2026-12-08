class_name TextPrompt
extends Control
## A small "type a name" dialog (used to rename shelves, CLAUDE.md section 4B).
## Enter confirms, Esc cancels. Only printable ASCII is kept because the pixel font has
## no other glyphs; the caller still sanitizes what it stores.

signal submitted(text: String)
signal cancelled

var _title: Label
var _edit: LineEdit
var _callback: Callable


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.07, 0.06, 0.08, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.custom_minimum_size = Vector2(200, 0)
	add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	panel.add_child(box)
	_title = Label.new()
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_color_override("font_color", UiStyle.ACCENT_DK)
	box.add_child(_title)
	_edit = LineEdit.new()
	_edit.custom_minimum_size = Vector2(180, 16)
	_edit.text_submitted.connect(func(_t: String) -> void: confirm())
	_edit.text_changed.connect(_on_text_changed)
	box.add_child(_edit)
	var hint := Label.new()
	hint.text = "Enter: save   Esc: cancel"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_color_override("font_color", UiStyle.MUTED)
	box.add_child(hint)
	hide()


func is_open() -> bool:
	return visible


## Opens the dialog. callback(text) runs on Enter (not on Esc).
func ask(title: String, initial: String, max_length: int, callback: Callable) -> void:
	_title.text = title
	_edit.max_length = max_length
	_edit.text = initial
	_callback = callback
	show()
	_edit.grab_focus()
	_edit.select_all()


func set_text(text: String) -> void:
	_edit.text = text


func confirm() -> void:
	if not visible:
		return
	var text := _edit.text
	hide()
	_edit.release_focus()
	if _callback.is_valid():
		_callback.call(text)
	submitted.emit(text)


func cancel() -> void:
	if not visible:
		return
	hide()
	_edit.release_focus()
	cancelled.emit()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		cancel()


func _on_text_changed(text: String) -> void:
	var clean := ""
	for i in text.length():
		var code := text.unicode_at(i)
		if code >= 32 and code <= 126:
			clean += text[i]
	if clean != text:
		var caret := _edit.caret_column
		_edit.text = clean
		_edit.caret_column = mini(caret, clean.length())
