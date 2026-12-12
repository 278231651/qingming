extends Control
## 弟子页：招募、培养

const Kit = preload("res://scripts/ui_kit.gd")
const Fmt = preload("res://scripts/fmt.gd")
const PORTRAITS := ["fan", "ling", "tian", "xian"]

signal open_disciple(index: int)

var game
var stone_label: Label
var count_label: Label
var sum_label: Label
var recruit_btn: Button
var recruit_label: Label
var scroll: ScrollContainer
var list: VBoxContainer
var _sig := ""
var _drag_start := Vector2.ZERO
var _dragging := false


func setup(g) -> void:
	game = g
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_PASS
	_build()
	game.changed.connect(refresh)
	refresh()


func _build() -> void:
	var title := Kit.glow("弟子", 40, Kit.GOLD_HI, 10)
	title.position = Vector2(40, 40)
	title.size = Vector2(300, 54)
	add_child(title)

	stone_label = Kit.label("灵石 0", 26, Kit.JADE)
	stone_label.position = Vector2(400, 52)
	stone_label.size = Vector2(280, 34)
	stone_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(stone_label)

	recruit_btn = Kit.flat_button(640, 96)
	recruit_btn.position = Vector2(40, 130)
	recruit_btn.size = Vector2(640, 96)
	add_child(recruit_btn)
	Kit.style_button(recruit_btn, Kit.JADE, true)

	recruit_label = Kit.glow("招募弟子", 30, Kit.JADE, 8)
	recruit_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	recruit_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	recruit_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	recruit_btn.add_child(recruit_label)
	recruit_btn.pressed.connect(_on_recruit)

	count_label = Kit.label("门中弟子 0 人", 20, Color(Kit.DIM.r, Kit.DIM.g, Kit.DIM.b, 0.6))
	count_label.position = Vector2(44, 250)
	count_label.size = Vector2(400, 28)
	add_child(count_label)

	scroll = ScrollContainer.new()
	scroll.position = Vector2(40, 292)
	scroll.size = Vector2(640, 800)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)

	list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 10)
	scroll.add_child(list)

	sum_label = Kit.label("", 19, Color(Kit.GOLD.r, Kit.GOLD.g, Kit.GOLD.b, 0.75))
	sum_label.position = Vector2(40, 1052)
	sum_label.size = Vector2(640, 28)
	sum_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(sum_label)

	var tip := Kit.label("品阶越高，加成越强 · 升级按第几重递增", 16,
		Color(Kit.DIM.r, Kit.DIM.g, Kit.DIM.b, 0.45))
	tip.position = Vector2(40, 1104)
	tip.size = Vector2(640, 24)
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(tip)


func _on_recruit() -> void:
	var d: Dictionary = game.recruit()
	if d.is_empty():
		_toast("灵石不足")
		return
	var l := Kit.glow("得 %s" % str(d["name"]), 30, game.RARITY[int(d["tier"])]["color"], 8)
	l.position = Vector2(140, 380)
	l.size = Vector2(440, 44)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(l)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(l, "position:y", 300.0, 0.9)
	tw.tween_property(l, "modulate:a", 0.0, 0.9)
	tw.chain().tween_callback(l.queue_free)


func _toast(text: String) -> void:
	var p := get_parent()
	if p and p.has_method("toast"):
		p.toast(text)


func refresh() -> void:
	if not is_visible_in_tree():
		return
	stone_label.text = "灵石 %s" % Fmt.num(game.stones)
	count_label.text = "门中弟子 %d 人" % game.disciples.size()
	sum_label.text = "灵气 +%.1f%%    ·    战力 +%.1f%%" % [
		game.disciple_qi_bonus() * 100.0, game.disciple_atk_bonus() * 100.0]
	recruit_label.text = "招募弟子  ·  %s 灵石" % Fmt.num(game.recruit_cost())

	var sig := ""
	for d in game.disciples:
		sig += "%s:%d:%d|" % [str(d["name"]), int(d["tier"]), int(d["level"])]
	if sig == _sig:
		return
	_sig = sig

	for c in list.get_children():
		c.queue_free()

	if game.disciples.is_empty():
		var empty := Kit.label("门下无人。去秘境取灵石，再来招募弟子。", 20,
			Color(Kit.DIM.r, Kit.DIM.g, Kit.DIM.b, 0.55))
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty.custom_minimum_size = Vector2(640, 0)
		list.add_child(empty)
		return

	for i in game.disciples.size():
		var d: Dictionary = game.disciples[i]
		var tier: int = int(d["tier"])
		var color: Color = game.RARITY[tier]["color"]

		var panel := PanelContainer.new()
		panel.custom_minimum_size = Vector2(640, 106)
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_theme_stylebox_override("panel",
			Kit.panel(Color(0.05, 0.08, 0.11, 0.88), Color(color.r, color.g, color.b, 0.32), 1, 14, 6))
		list.add_child(panel)

		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 12)
		panel.add_child(hb)

		var plate := Button.new()
		plate.custom_minimum_size = Vector2(74, 74)
		plate.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		plate.focus_mode = Control.FOCUS_NONE
		plate.add_theme_stylebox_override("normal",
			Kit.panel(Color(0.06, 0.09, 0.13, 0.95), Color(color.r, color.g, color.b, 0.55), 2, 37, 0))
		plate.add_theme_stylebox_override("hover",
			Kit.panel(Color(0.09, 0.13, 0.18, 0.95), Color(color.r, color.g, color.b, 0.85), 2, 37, 0))
		plate.add_theme_stylebox_override("pressed",
			Kit.panel(Color(0.12, 0.17, 0.22, 0.95), Color(color.r, color.g, color.b, 1.0), 2, 37, 0))
		plate.pressed.connect(func() -> void: open_disciple.emit(i))
		hb.add_child(plate)

		var portrait := TextureRect.new()
		portrait.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var path := "res://assets/portraits/%s.png" % game.disciple_portrait(d)
		if ResourceLoader.exists(path):
			portrait.texture = load(path)
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
		plate.add_child(portrait)

		var lv := VBoxContainer.new()
		lv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lv.alignment = BoxContainer.ALIGNMENT_CENTER
		lv.add_theme_constant_override("separation", 2)
		hb.add_child(lv)

		var head := HBoxContainer.new()
		head.add_theme_constant_override("separation", 8)
		lv.add_child(head)

		var nl := Kit.label(str(d["name"]), 25, color)
		head.add_child(nl)

		var tl := Kit.label(str(d.get("title", "")), 13, Color(Kit.DIM.r, Kit.DIM.g, Kit.DIM.b, 0.75))
		tl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		head.add_child(tl)

		var bl := Kit.label("%s品 · 灵气 +%.1f%% · 战力 +%.1f%%" % [
			str(game.RARITY[tier]["name"]),
			float(d["mult"]) * float(d["level"]) * 5.0,
			float(d["mult"]) * float(d["level"]) * 15.0], 16,
			Color(Kit.DIM.r, Kit.DIM.g, Kit.DIM.b, 0.8))
		lv.add_child(bl)

		var cl := Kit.label("升重需 %s 灵石" % Fmt.num(game.levelup_cost(i)), 13,
			Kit.GOLD if game.stones >= game.levelup_cost(i) else Color(Kit.DIM.r, Kit.DIM.g, Kit.DIM.b, 0.6))
		lv.add_child(cl)

		var up := Button.new()
		up.custom_minimum_size = Vector2(64, 64)
		up.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		up.focus_mode = Control.FOCUS_NONE
		var cost: float = game.levelup_cost(i)
		var affordable: bool = game.stones >= cost
		var gold := Kit.GOLD_HI if affordable else Color(Kit.DIM.r, Kit.DIM.g, Kit.DIM.b, 0.5)
		up.add_theme_stylebox_override("normal",
			Kit.panel(Color(0.10, 0.08, 0.05, 0.9), Color(gold.r, gold.g, gold.b, 0.45), 2, 32, 0))
		up.add_theme_stylebox_override("hover",
			Kit.panel(Color(0.16, 0.12, 0.06, 0.95), Color(gold.r, gold.g, gold.b, 0.9), 2, 32, 0))
		up.add_theme_stylebox_override("pressed",
			Kit.panel(Color(0.22, 0.17, 0.09, 0.95), gold, 2, 32, 0))
		var ul := Kit.label("升", 26, gold)
		ul.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		ul.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ul.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		up.add_child(ul)
		up.pressed.connect(_on_levelup.bind(i))
		hb.add_child(up)


func _on_row_input(event: InputEvent, index: int) -> void:
	var pressed := false
	if event is InputEventScreenTouch:
		pressed = event.pressed
	elif event is InputEventMouseButton:
		pressed = event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	if pressed:
		open_disciple.emit(index)


func _on_levelup(index: int) -> void:
	if not game.levelup(index):
		_toast("灵石不足")

func _input(event: InputEvent) -> void:
	if not visible or scroll == null:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_drag_start = event.position
			_dragging = false
		elif _dragging:
			_dragging = false
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		if not scroll.get_global_rect().has_point(_drag_start):
			return
		if absf(event.relative.y) > 0.4 or _dragging:
			_dragging = true
			scroll.scroll_vertical = int(scroll.scroll_vertical - event.relative.y)
			get_viewport().set_input_as_handled()
