extends Control
## 仙府页：真仙专属，九世飞升后开启

const Kit = preload("res://scripts/ui_kit.gd")
const Fmt = preload("res://scripts/fmt.gd")

var game
var insight_label: Label
var hint_label: Label
var _rows: Array = []


func setup(g) -> void:
	game = g
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_PASS
	_build()
	game.changed.connect(refresh)
	refresh()


func _build() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.02, 0.035, 0.05, 0.0)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	var title := Kit.glow("仙府", 40, Kit.GOLD_HI, 10)
	title.position = Vector2(40, 40)
	title.size = Vector2(300, 54)
	add_child(title)

	insight_label = Kit.label("仙缘 0", 26, Kit.PURPLE)
	insight_label.position = Vector2(400, 52)
	insight_label.size = Vector2(280, 34)
	insight_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(insight_label)

	hint_label = Kit.label("", 20, Color(Kit.DIM.r, Kit.DIM.g, Kit.DIM.b, 0.85))
	hint_label.position = Vector2(40, 120)
	hint_label.size = Vector2(640, 30)
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(hint_label)

	for i in game.MANOR.size():
		_rows.append(_make_row(game.MANOR[i], 200.0 + float(i) * 180.0))

	var tip := Kit.glow("仙府三重，皆为真仙长久之基", 16,
		Color(Kit.DIM.r, Kit.DIM.g, Kit.DIM.b, 0.7), 6)
	tip.position = Vector2(40, 760)
	tip.size = Vector2(640, 24)
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(tip)


func _make_row(def: Dictionary, y: float) -> Dictionary:
	var id := str(def["id"])
	var panel := PanelContainer.new()
	panel.position = Vector2(40, y)
	panel.custom_minimum_size = Vector2(640, 160)
	panel.add_theme_stylebox_override("panel",
		Kit.panel(Color(0.05, 0.07, 0.11, 0.9), Color(Kit.PURPLE.r, Kit.PURPLE.g, Kit.PURPLE.b, 0.28), 1, 16, 8))
	add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 12)
	panel.add_child(margin)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	margin.add_child(hb)

	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	left.add_theme_constant_override("separation", 4)
	hb.add_child(left)

	var nm := Kit.label(str(def["name"]), 26, Kit.PURPLE)
	left.add_child(nm)

	var dl := Kit.label(str(def["desc"]), 16, Color(Kit.DIM.r, Kit.DIM.g, Kit.DIM.b, 0.85))
	dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left.add_child(dl)

	var lvl := Kit.label("第 0 层", 15, Color(Kit.DIM.r, Kit.DIM.g, Kit.DIM.b, 0.75))
	left.add_child(lvl)

	var btn := Kit.flat_button(150, 64)
	btn.custom_minimum_size = Vector2(150, 64)
	btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var bl := Kit.label("营造", 18, Kit.GOLD_HI)
	bl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	btn.add_child(bl)
	btn.pressed.connect(func() -> void:
		if game.buy_manor(id):
			_toast("仙府营建")
		else:
			_toast("仙缘不足"))
	hb.add_child(btn)

	return {"id": id, "lvl": lvl, "cost": bl, "btn": btn}


func _toast(text: String) -> void:
	var p = get_parent()
	if p and p.has_method("toast"):
		p.toast(text)


func refresh() -> void:
	if not is_visible_in_tree():
		return
	insight_label.text = "仙缘 %d" % int(game.insight)
	if game.ascended:
		hint_label.text = "真仙 · 仙府已开"
		hint_label.add_theme_color_override("font_color", Kit.GOLD_HI)
	else:
		hint_label.text = "需九世轮回圆满、飞升上界后方可开启"
		hint_label.add_theme_color_override("font_color", Color(Kit.DIM.r, Kit.DIM.g, Kit.DIM.b, 0.7))

	for row in _rows:
		var id: String = row["id"]
		row["lvl"].text = "第 %d 层" % int(game.manor[id])
		var c: float = game.manor_cost(id)
		row["cost"].text = "营造\n%d 仙缘" % int(c)
		var ok: bool = game.ascended and game.insight >= c
		Kit.style_button(row["btn"], Kit.PURPLE, ok)
