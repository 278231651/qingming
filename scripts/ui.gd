extends CanvasLayer
## 界面外壳：分页、底栏、奇遇弹窗、飘字

const Kit = preload("res://scripts/ui_kit.gd")
const Fmt = preload("res://scripts/fmt.gd")

const PORTRAITS := ["fan", "ling", "tian", "xian"]

const PAGES := [
	{"script": "res://scripts/page_cultivate.gd", "name": "修炼"},
	{"script": "res://scripts/page_secret.gd", "name": "秘境"},
	{"script": "res://scripts/page_disciples.gd", "name": "弟子"},
	{"script": "res://scripts/page_equipment.gd", "name": "法宝"},
	{"script": "res://scripts/page_tongtian.gd", "name": "通天"},
	{"script": "res://scripts/page_path.gd", "name": "道途"},
	{"script": "res://scripts/page_manor.gd", "name": "仙府"},
]

var game
var root: Control
var pages: Array = []
var tab_labels: Array = []
var current := 0
var _modal: Control
var _toast_label: Label


func setup(g) -> void:
	game = g

	var theme := Theme.new()
	theme.default_font = Kit.font()
	theme.default_font_size = 24

	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = theme
	add_child(root)

	var scrim := ColorRect.new()
	scrim.name = "Scrim"
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scrim.color = Color(0.015, 0.03, 0.045, 0.0)
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(scrim)

	var holder := Control.new()
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.mouse_filter = Control.MOUSE_FILTER_PASS
	root.add_child(holder)

	for info in PAGES:
		var p := Control.new()
		p.set_script(load(str(info["script"])))
		p.visible = false
		holder.add_child(p)
		p.setup(game)
		pages.append(p)

	_build_tabs()
	_switch(0)

	game.offline_gain.connect(_show_offline)
	game.event_ready.connect(_show_event)
	game.rebirthed.connect(func(_g): _switch(0))
	game.enemy_killed.connect(_on_kill)
	game.item_dropped.connect(_on_drop)
	game.achievement_unlocked.connect(_on_achievement)
	for page in pages:
		if page.has_signal("open_disciple"):
			page.open_disciple.connect(_show_disciple)


# ——— 底栏 ———

func _build_tabs() -> void:
	var bg := ColorRect.new()
	bg.position = Vector2(0, 1146)
	bg.size = Vector2(720, 134)
	bg.color = Color(0.015, 0.03, 0.045, 0.94)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bg)

	var line := ColorRect.new()
	line.position = Vector2(0, 1146)
	line.size = Vector2(720, 1)
	line.color = Color(Kit.GOLD.r, Kit.GOLD.g, Kit.GOLD.b, 0.14)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(line)

	var tw := 720.0 / float(PAGES.size())
	for i in PAGES.size():
		var b := Kit.flat_button(tw, 96)
		b.position = Vector2(float(i) * tw, 1152)
		b.size = Vector2(tw, 96)
		var empty := StyleBoxEmpty.new()
		for s in ["normal", "hover", "pressed", "focus"]:
			b.add_theme_stylebox_override(s, empty)
		root.add_child(b)

		var l := Kit.label(str(PAGES[i]["name"]), 17, Kit.DIM)
		l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		b.add_child(l)
		tab_labels.append(l)

		var dot := ColorRect.new()
		dot.name = "Dot"
		dot.position = Vector2(tw * 0.5 - 16.0, 12)
		dot.size = Vector2(32, 3)
		dot.color = Color(Kit.GOLD.r, Kit.GOLD.g, Kit.GOLD.b, 0.0)
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(dot)

		b.pressed.connect(_switch.bind(i))


func _switch(index: int) -> void:
	current = index
	var scrim := root.get_node_or_null("Scrim")
	if scrim:
		scrim.color = Color(0.015, 0.03, 0.045, 0.0 if index == 0 else 0.55)
	if game:
		game.set_scene_visible(index == 0)
	for i in pages.size():
		pages[i].visible = i == index
		pages[i].set_process(i == index)
		if i == index and pages[i].has_method("refresh"):
			pages[i].refresh()
	for i in tab_labels.size():
		var l: Label = tab_labels[i]
		var active := i == index
		l.add_theme_color_override("font_color", Kit.GOLD_HI if active else Color(Kit.DIM.r, Kit.DIM.g, Kit.DIM.b, 0.65))
		var b: Button = l.get_parent()
		var dot := b.get_node_or_null("Dot")
		if dot:
			dot.color = Color(Kit.GOLD.r, Kit.GOLD.g, Kit.GOLD.b, 0.85 if active else 0.0)


# ——— 飘字 ———

func toast(text: String) -> void:
	if _toast_label and is_instance_valid(_toast_label):
		_toast_label.queue_free()
	_toast_label = Kit.glow(text, 22, Kit.GOLD_HI, 8)
	_toast_label.position = Vector2(40, 1050)
	_toast_label.size = Vector2(640, 34)
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.modulate.a = 0.0
	root.add_child(_toast_label)
	var tw := create_tween()
	tw.tween_property(_toast_label, "modulate:a", 1.0, 0.10)
	tw.tween_interval(1.0)
	tw.tween_property(_toast_label, "modulate:a", 0.0, 0.40)
	tw.tween_callback(_toast_label.queue_free)


func _on_kill(_floor: int, _stones: float) -> void:
	pass


func _on_drop(it: Dictionary) -> void:
	var col: Color = game.RARITY_COLORS[int(it["rarity"])]
	var l := Kit.glow("得法宝 · %s" % str(it["name"]), 22, col, 8)
	l.position = Vector2(40, 1006)
	l.size = Vector2(640, 34)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.modulate.a = 0.0
	root.add_child(l)
	var tw := create_tween()
	tw.tween_property(l, "modulate:a", 1.0, 0.12)
	tw.tween_interval(1.2)
	tw.tween_property(l, "modulate:a", 0.0, 0.5)
	tw.tween_callback(l.queue_free)


func _on_achievement(name: String, desc: String, reward: String) -> void:
	var panel := PanelContainer.new()
	panel.position = Vector2(60, 18)
	panel.custom_minimum_size = Vector2(600, 84)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel",
		Kit.panel(Color(0.07, 0.05, 0.02, 0.96), Color(Kit.GOLD.r, Kit.GOLD.g, Kit.GOLD.b, 0.7), 2, 16, 18))
	root.add_child(panel)
	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 2)
	panel.add_child(vb)
	var t1 := Kit.glow("成就 · %s" % name, 26, Kit.GOLD_HI, 8)
	t1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t1)
	var t2 := Kit.label("%s   %s" % [desc, reward], 16, Color(Kit.PAPER.r, Kit.PAPER.g, Kit.PAPER.b, 0.85))
	t2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t2)
	panel.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(panel, "modulate:a", 1.0, 0.2)
	tw.tween_interval(2.2)
	tw.tween_property(panel, "modulate:a", 0.0, 0.5)
	tw.tween_callback(panel.queue_free)


# ——— 奇遇 ———

func _show_event(ev: Dictionary) -> void:
	if _modal and is_instance_valid(_modal):
		return

	var overlay := Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(overlay)
	_modal = overlay

	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.01, 0.02, 0.03, 0.70)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.add_child(dim)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(608, 0)
	panel.add_theme_stylebox_override("panel",
		Kit.panel(Color(0.04, 0.07, 0.10, 0.97), Color(Kit.GOLD.r, Kit.GOLD.g, Kit.GOLD.b, 0.5), 1, 20, 26))
	overlay.add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 26)
	margin.add_theme_constant_override("margin_right", 26)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_bottom", 24)
	panel.add_child(margin)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	margin.add_child(vb)

	var tl := Kit.glow(str(ev["title"]), 30, Kit.GOLD_HI, 8)
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(tl)

	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(0, 1)
	rule.color = Color(Kit.GOLD.r, Kit.GOLD.g, Kit.GOLD.b, 0.16)
	vb.add_child(rule)

	var body := Kit.label(str(ev["text"]), 19, Color(Kit.PAPER.r, Kit.PAPER.g, Kit.PAPER.b, 0.84))
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(540, 0)
	vb.add_child(body)

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 6)
	vb.add_child(gap)

	var choices: Array = ev["choices"]
	for i in choices.size():
		var b := Kit.flat_button(540, 62)
		b.custom_minimum_size = Vector2(540, 62)
		Kit.style_button(b, Kit.GOLD, true)
		var l := Kit.label(str(choices[i]["text"]), 19, Kit.PAPER)
		l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		b.add_child(l)
		b.pressed.connect(_on_choice.bind(i))
		vb.add_child(b)

	_center_modal.call_deferred(panel)


func _center_modal(panel: PanelContainer) -> void:
	if not is_instance_valid(panel):
		return
	panel.position = Vector2(56, clampf(560.0 - panel.size.y * 0.5, 180.0, 460.0))


func _on_choice(index: int) -> void:
	game.resolve_event(index)
	if _modal and is_instance_valid(_modal):
		_modal.queue_free()
		_modal = null


# ——— 弟子详情 ———

func _show_disciple(index: int) -> void:
	if index < 0 or index >= game.disciples.size():
		return
	if _modal and is_instance_valid(_modal):
		_modal.queue_free()
		_modal = null

	var d: Dictionary = game.disciples[index]
	var tier: int = int(d["tier"])
	var color: Color = game.RARITY_COLORS[tier]

	var overlay := Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(overlay)
	_modal = overlay

	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.01, 0.02, 0.03, 0.72)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.add_child(dim)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(600, 0)
	panel.add_theme_stylebox_override("panel",
		Kit.panel(Color(0.04, 0.07, 0.10, 0.98), Color(color.r, color.g, color.b, 0.55), 1, 20, 26))
	overlay.add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 26)
	margin.add_theme_constant_override("margin_right", 26)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_bottom", 24)
	panel.add_child(margin)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	margin.add_child(vb)

	# 头像
	var plate := Panel.new()
	plate.custom_minimum_size = Vector2(150, 150)
	plate.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	plate.add_theme_stylebox_override("panel",
		Kit.panel(Color(0.06, 0.09, 0.13, 1.0), Color(color.r, color.g, color.b, 0.6), 2, 75, 12))
	vb.add_child(plate)

	var portrait := TextureRect.new()
	portrait.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var path := "res://assets/portraits/%s.png" % game.disciple_portrait(d)
	if ResourceLoader.exists(path):
		portrait.texture = load(path)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_child(portrait)

	var nm := Kit.glow(str(d["name"]), 34, color, 8)
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(nm)

	var school: Dictionary = game.SCHOOLS[int(d.get("school", 0))]
	var tag := Kit.label("%s · %s · %s · 第 %d 重" % [
		str(d.get("title", "")), str(game.RARITY_NAMES[tier]),
		str(school["name"]), int(d["level"])], 16,
		Color(Kit.DIM.r, Kit.DIM.g, Kit.DIM.b, 0.85))
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(tag)

	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(0, 1)
	rule.color = Color(color.r, color.g, color.b, 0.25)
	vb.add_child(rule)

	var story := Kit.label(str(d.get("story", "")), 17,
		Color(Kit.PAPER.r, Kit.PAPER.g, Kit.PAPER.b, 0.78))
	story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	story.custom_minimum_size = Vector2(540, 0)
	vb.add_child(story)

	var bonus := Kit.label("灵气 +%.1f%%    战力 +%.1f%%" % [
		float(d["mult"]) * float(d["level"]) * 5.0,
		float(d["mult"]) * float(d["level"]) * 15.0], 18, Kit.JADE)
	bonus.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(bonus)

	var cost: float = game.levelup_cost(index)
	var up := Kit.flat_button(540, 64)
	up.custom_minimum_size = Vector2(540, 64)
	Kit.style_button(up, Kit.GOLD, game.stones >= cost)
	var ul := Kit.label("提升修为  ·  %s 灵石" % Fmt.num(cost), 20, Kit.GOLD_HI)
	ul.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ul.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ul.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	up.add_child(ul)
	up.pressed.connect(func() -> void:
		if game.levelup(index):
			toast("修为提升")
			_show_disciple(index)
		else:
			toast("灵石不足"))
	vb.add_child(up)

	var close := Kit.flat_button(540, 56)
	close.custom_minimum_size = Vector2(540, 56)
	Kit.style_button(close, Kit.DIM, false)
	var cl := Kit.label("收起", 18, Color(Kit.DIM.r, Kit.DIM.g, Kit.DIM.b, 0.9))
	cl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	close.add_child(cl)
	close.pressed.connect(func() -> void:
		if is_instance_valid(overlay):
			overlay.queue_free()
		_modal = null)
	vb.add_child(close)

	_center_modal.call_deferred(panel)


# ——— 离线 ———

func _show_offline(amount: float, seconds: float) -> void:
	var panel := PanelContainer.new()
	panel.position = Vector2(70, 420)
	panel.custom_minimum_size = Vector2(580, 210)
	panel.add_theme_stylebox_override("panel",
		Kit.panel(Color(0.04, 0.07, 0.10, 0.95), Color(Kit.GOLD.r, Kit.GOLD.g, Kit.GOLD.b, 0.45), 1, 18, 20))
	root.add_child(panel)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 8)
	panel.add_child(vb)

	var t1 := Kit.glow("闭关 %s" % Fmt.duration(seconds), 30, Kit.GOLD_HI, 8)
	t1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t1)

	var t2 := Kit.label("引气入体，得灵气 %s" % Fmt.num(amount), 22, Kit.PAPER)
	t2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t2)

	var t3 := Kit.label("轻触收起", 17, Color(Kit.DIM.r, Kit.DIM.g, Kit.DIM.b, 0.8))
	t3.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t3)

	panel.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventScreenTouch and e.pressed:
			panel.queue_free()
		elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			panel.queue_free())

	var tw := create_tween()
	tw.tween_interval(6.0)
	tw.tween_callback(func() -> void:
		if is_instance_valid(panel):
			panel.queue_free())
