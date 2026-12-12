extends Control
## 道途页：转世重修与天赋

const Kit = preload("res://scripts/ui_kit.gd")
const Fmt = preload("res://scripts/fmt.gd")

var game
var insight_label: Label
var rebirth_btn: Button
var rebirth_label: Label
var rebirth_hint: Label
var _talent_rows: Array = []


func setup(g) -> void:
	game = g
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_PASS
	_build()
	game.changed.connect(refresh)
	refresh()


func _build() -> void:
	var title := Kit.glow("道途", 40, Kit.GOLD_HI, 10)
	title.position = Vector2(40, 40)
	title.size = Vector2(300, 54)
	add_child(title)

	insight_label = Kit.label("仙缘 0", 26, Kit.PURPLE)
	insight_label.position = Vector2(400, 52)
	insight_label.size = Vector2(280, 34)
	insight_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(insight_label)

	# 转世
	rebirth_btn = Kit.flat_button(640, 130)
	rebirth_btn.position = Vector2(40, 116)
	rebirth_btn.size = Vector2(640, 130)
	rebirth_btn.pivot_offset = Vector2(320, 65)
	add_child(rebirth_btn)

	var vb := VBoxContainer.new()
	vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 2)
	rebirth_btn.add_child(vb)

	rebirth_label = Kit.glow("转世重修", 32, Kit.PURPLE, 8)
	rebirth_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(rebirth_label)

	rebirth_hint = Kit.label("", 17, Color(Kit.DIM.r, Kit.DIM.g, Kit.DIM.b, 0.8))
	rebirth_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(rebirth_hint)

	rebirth_btn.pressed.connect(_on_rebirth)

	Kit.section_title("天赋 · 以仙缘参悟", 282, self)

	for i in game.TALENTS.size():
		_talent_rows.append(_make_talent(game.TALENTS[i], 322.0 + i * 148.0))


func _make_talent(def: Dictionary, y: float) -> Dictionary:
	var id: String = def["id"]

	var panel := PanelContainer.new()
	panel.position = Vector2(40, y)
	panel.custom_minimum_size = Vector2(640, 132)
	panel.add_theme_stylebox_override("panel",
		Kit.panel(Color(0.05, 0.08, 0.11, 0.86), Color(Kit.PURPLE.r, Kit.PURPLE.g, Kit.PURPLE.b, 0.22), 1, 14, 6))
	add_child(panel)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 14)
	panel.add_child(hb)

	var icon := Kit.glow(str(def["icon"]), 34, Kit.PURPLE, 6)
	icon.custom_minimum_size = Vector2(64, 0)
	icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	icon.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hb.add_child(icon)

	var mid := VBoxContainer.new()
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.alignment = BoxContainer.ALIGNMENT_CENTER
	mid.add_theme_constant_override("separation", 2)
	hb.add_child(mid)

	var nl := Kit.label(str(def["name"]), 25, Kit.GOLD)
	mid.add_child(nl)
	var dl := Kit.label(str(def["desc"]), 16, Color(Kit.DIM.r, Kit.DIM.g, Kit.DIM.b, 0.8))
	mid.add_child(dl)

	var lvl := Kit.label("第 0 层", 17, Color(Kit.DIM.r, Kit.DIM.g, Kit.DIM.b, 0.75))
	lvl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(lvl)

	var up := Kit.flat_button(130, 64)
	up.custom_minimum_size = Vector2(130, 64)
	up.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	Kit.style_button(up, Kit.PURPLE, true)
	var ul := Kit.label("参悟\n1 仙缘", 15, Kit.PURPLE)
	ul.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ul.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ul.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	up.add_child(ul)
	up.pressed.connect(_on_talent.bind(id))
	hb.add_child(up)

	return {"id": id, "lvl": lvl, "btn": up, "cost": ul}


func _on_talent(id: String) -> void:
	if not game.buy_talent(id):
		_toast("仙缘不足")


func _on_rebirth() -> void:
	if game.ascended:
		return
	if game.can_ascend():
		if game.ascend():
			_toast("飞升上界 · 成就真仙")
		return
	if not game.can_rebirth():
		_toast("需元婴期方可转世")
		return
	game.do_rebirth()
	_toast("转世重修，仙缘 +%s" % Fmt.num(game.insight))


func _toast(text: String) -> void:
	var p := get_parent()
	if p and p.has_method("toast"):
		p.toast(text)


func refresh() -> void:
	if not is_visible_in_tree():
		return
	insight_label.text = "仙缘 %d" % int(game.insight)
	if game.ascended:
		rebirth_label.text = "真 仙"
		rebirth_hint.text = "已飞升上界 · 仙府已开"
		Kit.style_button(rebirth_btn, Kit.GOLD, false)
		return
	if game.can_ascend():
		rebirth_label.text = "飞升上界"
		rebirth_hint.text = "九世圆满 · 成就真仙，解锁仙府"
		Kit.style_button(rebirth_btn, Kit.GOLD_HI, true)
		return
	rebirth_hint.text = "得仙缘 +%d · 第 %d 世 / 共 9 世" % [int(game.rebirth_gain()), mini(game.rebirths + 1, 9)]
	var need: Array = []
	if game.rebirths < 9:
		need.append("九世轮回（%d/9）" % game.rebirths)
	if game.artifacts.size() < game.TONGTIAN.size():
		need.append("通天路全通（%d/%d）" % [game.artifacts.size(), game.TONGTIAN.size()])
	if not need.is_empty():
		rebirth_hint.text += " · 飞升还需 " + "、".join(need)
	var ok: bool = game.can_rebirth()
	Kit.style_button(rebirth_btn, Kit.PURPLE, ok)
	rebirth_label.add_theme_color_override("font_color",
		Kit.PURPLE if ok else Color(Kit.DIM.r, Kit.DIM.g, Kit.DIM.b, 0.8))

	for row in _talent_rows:
		var id: String = row["id"]
		row["lvl"].text = "第 %d 层" % int(game.talents[id])
		row["cost"].text = "参悟\n%d 仙缘" % int(game.talent_cost(id))
		var can: bool = game.insight >= game.talent_cost(id)
		Kit.style_button(row["btn"], Kit.PURPLE, can)
