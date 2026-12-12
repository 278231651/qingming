extends Control
## 法宝页：三格法宝位（强化 / 升星 / 套装）、秘库、装备与分解

const Kit = preload("res://scripts/ui_kit.gd")
const Fmt = preload("res://scripts/fmt.gd")

var game
var stone_label: Label
var bonus_label: Label
var set_label: Label
var count_label: Label
var scroll: ScrollContainer
var list: VBoxContainer
var _rows := {}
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
	var title := Kit.glow("法宝", 40, Kit.GOLD_HI, 10)
	title.position = Vector2(40, 40)
	title.size = Vector2(300, 54)
	add_child(title)

	stone_label = Kit.label("灵石 0", 26, Kit.JADE)
	stone_label.position = Vector2(400, 52)
	stone_label.size = Vector2(280, 34)
	stone_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(stone_label)

	bonus_label = Kit.label("", 16, Color(Kit.GOLD.r, Kit.GOLD.g, Kit.GOLD.b, 0.8))
	bonus_label.position = Vector2(40, 98)
	bonus_label.size = Vector2(640, 24)
	add_child(bonus_label)

	set_label = Kit.label("", 15, Color(Kit.PURPLE.r, Kit.PURPLE.g, Kit.PURPLE.b, 0.85))
	set_label.position = Vector2(40, 124)
	set_label.size = Vector2(640, 22)
	add_child(set_label)

	for i in game.EQUIP_SLOTS.size():
		var slot: Dictionary = game.EQUIP_SLOTS[i]
		_rows[str(slot["id"])] = _make_slot_row(slot, 150.0 + float(i) * 142.0)

	count_label = Kit.label("秘库 0/24", 18, Color(Kit.DIM.r, Kit.DIM.g, Kit.DIM.b, 0.6))
	count_label.position = Vector2(44, 588)
	count_label.size = Vector2(400, 26)
	add_child(count_label)

	scroll = ScrollContainer.new()
	scroll.position = Vector2(40, 620)
	scroll.size = Vector2(640, 472)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)

	list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)

	var tip := Kit.label("强化提升词条 · 升星吞同槽法宝 · 同门道统凑齐有额外加成", 15,
		Color(Kit.DIM.r, Kit.DIM.g, Kit.DIM.b, 0.45))
	tip.position = Vector2(30, 1104)
	tip.size = Vector2(660, 24)
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(tip)


func _make_slot_row(slot: Dictionary, y: float) -> Dictionary:
	var sid := str(slot["id"])
	var panel := PanelContainer.new()
	panel.position = Vector2(40, y)
	panel.custom_minimum_size = Vector2(640, 132)
	panel.add_theme_stylebox_override("panel",
		Kit.panel(Color(0.05, 0.08, 0.11, 0.88), Color(Kit.GOLD.r, Kit.GOLD.g, Kit.GOLD.b, 0.20), 1, 14, 6))
	add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_bottom", 10)
	panel.add_child(margin)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	margin.add_child(hb)

	var plate := Panel.new()
	plate.custom_minimum_size = Vector2(74, 74)
	plate.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var pstyle := Kit.panel(Color(0.07, 0.11, 0.15, 0.95), Color(Kit.GOLD.r, Kit.GOLD.g, Kit.GOLD.b, 0.22), 1, 37, 0)
	plate.add_theme_stylebox_override("panel", pstyle)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(plate)

	var icon := TextureRect.new()
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icon.offset_left = 7
	icon.offset_top = 7
	icon.offset_right = -7
	icon.offset_bottom = -7
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_child(icon)

	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	left.add_theme_constant_override("separation", 2)
	hb.add_child(left)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	left.add_child(head)

	var slot_name := Kit.label(str(slot["name"]), 13, Color(Kit.DIM.r, Kit.DIM.g, Kit.DIM.b, 0.55))
	slot_name.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(slot_name)

	var nm := Kit.label("空", 21, Color(Kit.DIM.r, Kit.DIM.g, Kit.DIM.b, 0.5))
	head.add_child(nm)

	var tag := Kit.label("", 12, Color(Kit.DIM.r, Kit.DIM.g, Kit.DIM.b, 0.7))
	tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(tag)

	var meta := Kit.label("", 14, Kit.GOLD_HI)
	left.add_child(meta)

	var af := Kit.label("", 12, Color(Kit.PAPER.r, Kit.PAPER.g, Kit.PAPER.b, 0.72))
	af.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left.add_child(af)

	var btns := VBoxContainer.new()
	btns.add_theme_constant_override("separation", 6)
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_child(btns)

	var eb := Kit.flat_button(104, 54)
	eb.custom_minimum_size = Vector2(104, 54)
	eb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var el := Kit.label("强化", 14, Kit.GOLD_HI)
	el.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	el.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	el.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	eb.add_child(el)
	eb.pressed.connect(_on_enhance.bind(sid))
	btns.add_child(eb)

	var sb := Kit.flat_button(104, 54)
	sb.custom_minimum_size = Vector2(104, 54)
	sb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var sl := Kit.label("升星", 14, Kit.PURPLE)
	sl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sb.add_child(sl)
	sb.pressed.connect(_on_star.bind(sid))
	btns.add_child(sb)

	return {"name": nm, "tag": tag, "meta": meta, "affix": af, "icon": icon,
		"enhance_btn": eb, "enhance_lbl": el, "star_btn": sb, "star_lbl": sl}


func _decorate_icon(icon: TextureRect, slot: String, size: float) -> void:
	icon.pivot_offset = Vector2(size * 0.5, size * 0.5)
	if slot == "sword":
		icon.rotation = deg_to_rad(-32.0)


func _icon(slot: String, it: Dictionary) -> Texture2D:
	var art := int(it.get("art", 0))
	var path := "res://assets/icons/%s_%d.png" % [slot, art]
	if ResourceLoader.exists(path):
		return load(path)
	return null


func _affix_text(it: Dictionary, sep: String) -> String:
	var parts: Array = []
	var m: float = game.item_mult(it)
	for a in it["affixes"]:
		var k := str(a["k"])
		var label := k
		for d in game.AFFIX_DEFS:
			if str(d["k"]) == k:
				label = str(d["name"])
		parts.append("%s +%.1f%%" % [label, float(a["v"]) * m])
	return sep.join(parts)


func _sig_now() -> String:
	var s := ""
	for i in game.EQUIP_SLOTS.size():
		var it: Dictionary = game.equipment[str(game.EQUIP_SLOTS[i]["id"])]
		if it.is_empty():
			s += "0|"
		else:
			s += "%d.%d.%d|" % [int(it["uid"]), int(it.get("plus", 0)), int(it.get("stars", 0))]
	for it in game.inventory:
		s += "%d|" % int(it["uid"])
	return s


func refresh() -> void:
	if not is_visible_in_tree():
		return
	stone_label.text = "灵石 %s" % Fmt.num(game.stones)
	bonus_label.text = "灵气 +%.1f%%    战力 +%.1f%%    灵石 +%.1f%%    离线 +%.1f%%" % [
		game.equip_bonus("qi"), game.equip_bonus("atk"),
		game.equip_bonus("stone"), game.equip_bonus("offline")]

	var info: Dictionary = game.set_bonus_info()
	if int(info["n"]) == 0:
		set_label.text = "道统：尚未成形（同门道统两件起有加成）"
		set_label.add_theme_color_override("font_color", Color(Kit.DIM.r, Kit.DIM.g, Kit.DIM.b, 0.55))
	else:
		var school: Dictionary = game.SCHOOLS[int(info["school"])]
		var extra := "灵气 +%.0f%%" % float(info["qi"])
		if float(info["atk"]) > 0.0:
			extra += " · 战力 +%.0f%%" % float(info["atk"])
		set_label.text = "道统：%s ×%d · %s" % [str(school["name"]), int(info["n"]), extra]
		set_label.add_theme_color_override("font_color", Color(school["color"].r, school["color"].g, school["color"].b, 0.9))

	count_label.text = "秘库 %d/24" % game.inventory.size()

	for i in game.EQUIP_SLOTS.size():
		var sid := str(game.EQUIP_SLOTS[i]["id"])
		var row: Dictionary = _rows[sid]
		var it: Dictionary = game.equipment[sid]
		row["icon"].texture = null if it.is_empty() else _icon(sid, it)
		row["icon"].rotation = 0.0
		if not it.is_empty():
			_decorate_icon(row["icon"], sid, 70.0)
		if it.is_empty():
			row["name"].text = "空"
			row["name"].add_theme_color_override("font_color", Color(Kit.DIM.r, Kit.DIM.g, Kit.DIM.b, 0.5))
			row["tag"].text = ""
			row["meta"].text = "从秘库装备法宝后可强化"
			row["affix"].text = ""
			row["enhance_lbl"].text = "强化"
			row["star_lbl"].text = "升星"
			Kit.style_button(row["enhance_btn"], Kit.GOLD, false)
			Kit.style_button(row["star_btn"], Kit.PURPLE, false)
			continue

		var col: Color = game.RARITY_COLORS[int(it["rarity"])]
		row["name"].text = str(it["name"])
		row["name"].add_theme_color_override("font_color", col)
		var school: Dictionary = game.SCHOOLS[int(it.get("school", 0))]
		row["tag"].text = "%s · %s · 第%d层" % [
			str(game.RARITY_NAMES[int(it["rarity"])]), str(school["name"]), int(it["ilvl"])]
		var plus := int(it.get("plus", 0))
		var stars := int(it.get("stars", 0))
		var star_txt := "★".repeat(stars) if stars > 0 else ""
		row["meta"].text = "强化 +%d%s%s" % [plus, "    " if star_txt != "" else "", star_txt]
		row["affix"].text = _affix_text(it, "   ")

		var ec: float = game.enhance_cost(it)
		if plus >= game.MAX_PLUS:
			row["enhance_lbl"].text = "强化\n已满"
			Kit.style_button(row["enhance_btn"], Kit.GOLD, false)
		else:
			row["enhance_lbl"].text = "强化\n%s" % Fmt.num(ec)
			Kit.style_button(row["enhance_btn"], Kit.GOLD, game.stones >= ec)

		var need: int = game.star_materials(it)
		var have: int = game.star_ready_count(sid)
		if stars >= game.MAX_STARS:
			row["star_lbl"].text = "升星\n已满"
			Kit.style_button(row["star_btn"], Kit.PURPLE, false)
		else:
			row["star_lbl"].text = "升星 %d/%d\n%s" % [mini(have, need), need, Fmt.num(game.star_cost(it))]
			Kit.style_button(row["star_btn"], Kit.PURPLE, have >= need and game.stones >= game.star_cost(it))

	var sig := _sig_now()
	if sig == _sig:
		return
	_sig = sig

	for c in list.get_children():
		c.queue_free()

	if game.inventory.is_empty():
		var empty := Kit.label("秘库空空。去秘境斩妖，法宝会自己出来。", 19,
			Color(Kit.DIM.r, Kit.DIM.g, Kit.DIM.b, 0.55))
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty.custom_minimum_size = Vector2(640, 0)
		list.add_child(empty)
		return

	for i in game.inventory.size():
		list.add_child(_make_row(i, game.inventory[i]))


func _make_row(index: int, it: Dictionary) -> PanelContainer:
	var rarity: int = int(it["rarity"])
	var col: Color = game.RARITY_COLORS[rarity]

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(640, 100)
	panel.add_theme_stylebox_override("panel",
		Kit.panel(Color(0.05, 0.08, 0.11, 0.88), Color(col.r, col.g, col.b, 0.30), 1, 12, 4))

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	panel.add_child(margin)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	margin.add_child(hb)

	var plate := Panel.new()
	plate.custom_minimum_size = Vector2(54, 54)
	plate.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	plate.add_theme_stylebox_override("panel",
		Kit.panel(Color(0.07, 0.11, 0.15, 0.95), Color(col.r, col.g, col.b, 0.35), 1, 27, 0))
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(plate)

	var icon := TextureRect.new()
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icon.offset_left = 5
	icon.offset_top = 5
	icon.offset_right = -5
	icon.offset_bottom = -5
	icon.texture = _icon(str(it["slot"]), it)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_child(icon)
	_decorate_icon(icon, str(it["slot"]), 44.0)

	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 1)
	hb.add_child(left)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	left.add_child(head)

	var nm := Kit.label(str(it["name"]), 21, col)
	head.add_child(nm)

	var school: Dictionary = game.SCHOOLS[int(it.get("school", 0))]
	var tag := Kit.label("%s · %s · 第%d层" % [
		str(game.RARITY_NAMES[rarity]), str(school["name"]), int(it["ilvl"])], 12,
		Color(Kit.DIM.r, Kit.DIM.g, Kit.DIM.b, 0.7))
	tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(tag)

	var equipped: Dictionary = game.equipment[str(it["slot"])]
	if game.item_score(it) > game.item_score(equipped):
		var better := Kit.label("↑更优", 13, Color(0.55, 0.95, 0.7))
		better.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		head.add_child(better)

	var af := Kit.label(_affix_text(it, "   "), 13, Color(Kit.PAPER.r, Kit.PAPER.g, Kit.PAPER.b, 0.72))
	af.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left.add_child(af)

	var up := Kit.flat_button(84, 54)
	up.custom_minimum_size = Vector2(84, 54)
	up.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	Kit.style_button(up, Kit.GOLD, true)
	var ul := Kit.label("装备", 17, Kit.GOLD_HI)
	ul.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ul.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ul.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	up.add_child(ul)
	up.pressed.connect(_on_equip.bind(index))
	hb.add_child(up)

	var de := Kit.flat_button(72, 54)
	de.custom_minimum_size = Vector2(72, 54)
	de.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	Kit.style_button(de, Kit.DIM, false)
	var dl := Kit.label("分解\n%s" % Fmt.num(game.salvage_value(it)), 12, Color(Kit.DIM.r, Kit.DIM.g, Kit.DIM.b, 0.9))
	dl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	de.add_child(dl)
	de.pressed.connect(_on_salvage.bind(index))
	hb.add_child(de)

	return panel


func _on_equip(index: int) -> void:
	if game.equip_item(index):
		_toast("已装备")


func _on_salvage(index: int) -> void:
	if index < 0 or index >= game.inventory.size():
		return
	var gain: float = game.salvage_value(game.inventory[index])
	if game.salvage_item(index):
		_toast("分解得 %s 灵石" % Fmt.num(gain))


func _on_enhance(slot_id: String) -> void:
	if not game.enhance(slot_id):
		_toast("灵石不足或已强化至顶")
	else:
		_toast("强化成功")


func _on_star(slot_id: String) -> void:
	var it: Dictionary = game.equipment.get(slot_id, {})
	if it.is_empty():
		return
	if int(it.get("stars", 0)) >= game.MAX_STARS:
		_toast("已满星")
		return
	if game.star_ready_count(slot_id) < game.star_materials(it):
		_toast("同槽法宝不足")
		return
	if not game.star_up(slot_id):
		_toast("灵石不足")
	else:
		_toast("升星成功")


func _toast(text: String) -> void:
	var p = get_parent()
	if p and p.has_method("toast"):
		p.toast(text)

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
