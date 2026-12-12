extends Control
## 修炼页：境界 / 灵气 / 打坐 / 突破 / 功法

const Kit = preload("res://scripts/ui_kit.gd")
const Fmt = preload("res://scripts/fmt.gd")

var game
var buy_many := false
var _many_btn: Button
var realm_label: Label
var sub_label: Label
var qi_label: Label
var rate_label: Label
var bar_fill: ColorRect
var break_btn: Button
var break_label: Label
var break_hint: Label
var _break_ready := false
var _pulse: Tween
var _list: VBoxContainer
var _scroll: ScrollContainer
var _drag_start := Vector2.ZERO
var _dragging := false
var _rows: Array = []
var _sig := -1
var _tree_cap: Label
var _orb: Panel
var _orb_tween: Tween


func setup(g) -> void:
	game = g
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_PASS
	_build()
	game.changed.connect(refresh)
	game.burst_spawned.connect(_spawn_orb)
	game.burst_activated.connect(_on_burst)
	refresh()


func _build() -> void:
	var brand := Kit.label("青冥问道", 24, Color(Kit.GOLD.r, Kit.GOLD.g, Kit.GOLD.b, 0.50))
	brand.position = Vector2(32, 26)
	brand.size = Vector2(300, 32)
	add_child(brand)

	var ver := Kit.label("卷一 · 云海", 17, Color(Kit.DIM.r, Kit.DIM.g, Kit.DIM.b, 0.45))
	ver.position = Vector2(450, 30)
	ver.size = Vector2(240, 26)
	ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(ver)

	realm_label = Kit.glow("炼气期", 56, Kit.GOLD_HI, 13)
	realm_label.position = Vector2(40, 66)
	realm_label.size = Vector2(640, 76)
	realm_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(realm_label)

	sub_label = Kit.label("引气入体 · 洗髓伐骨", 20, Color(Kit.DIM.r, Kit.DIM.g, Kit.DIM.b, 0.85))
	sub_label.position = Vector2(40, 142)
	sub_label.size = Vector2(640, 28)
	sub_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(sub_label)

	qi_label = Kit.glow("0", 74, Kit.PAPER, 11)
	qi_label.position = Vector2(30, 178)
	qi_label.size = Vector2(660, 98)
	qi_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(qi_label)

	rate_label = Kit.label("每秒 +1.0 灵气", 21, Color(Kit.JADE.r, Kit.JADE.g, Kit.JADE.b, 0.9))
	rate_label.position = Vector2(40, 280)
	rate_label.size = Vector2(640, 28)
	rate_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(rate_label)

	var bar_bg := ColorRect.new()
	bar_bg.position = Vector2(90, 322)
	bar_bg.size = Vector2(540, 3)
	bar_bg.color = Color(1, 1, 1, 0.10)
	bar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bar_bg)

	bar_fill = ColorRect.new()
	bar_fill.position = Vector2(90, 321)
	bar_fill.size = Vector2(0, 5)
	bar_fill.color = Color(0.98, 0.84, 0.55, 0.85)
	bar_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bar_fill)

	# 打坐：点灵台取气
	var tap := Kit.flat_button(300, 300)
	tap.position = Vector2(210, 362)
	StyleNull(tap)
	tap.pressed.connect(_on_tap)
	add_child(tap)

	var hint := Kit.label("轻触灵台 · 打坐引气", 16, Color(Kit.DIM.r, Kit.DIM.g, Kit.DIM.b, 0.40))
	hint.position = Vector2(210, 672)
	hint.size = Vector2(300, 24)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(hint)

	# 突破
	break_btn = Kit.flat_button(640, 78)
	break_btn.position = Vector2(40, 694)
	break_btn.size = Vector2(640, 78)
	break_btn.pivot_offset = Vector2(320, 39)
	add_child(break_btn)

	var vb := VBoxContainer.new()
	vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 1)
	break_btn.add_child(vb)

	break_label = Kit.glow("突破 · 筑基", 30, Kit.GOLD_HI, 9)
	break_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(break_label)

	break_hint = Kit.label("", 17, Color(Kit.DIM.r, Kit.DIM.g, Kit.DIM.b, 0.8))
	break_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(break_hint)

	break_btn.pressed.connect(_try_break)
	_style_break(false)

	# 连续购买开关
	_many_btn = Kit.flat_button(260, 36)
	_many_btn.position = Vector2(230, 1104)
	_many_btn.size = Vector2(260, 36)
	Kit.style_button(_many_btn, Kit.JADE, false)
	var ml := Kit.label("连续购买 ×10：关", 15, Color(Kit.DIM.r, Kit.DIM.g, Kit.DIM.b, 0.9))
	ml.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ml.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ml.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_many_btn.add_child(ml)
	_many_btn.set_meta("label", ml)
	_many_btn.pressed.connect(_toggle_many)
	add_child(_many_btn)

	# 功法树（滚动列表）
	_tree_cap = Kit.label("功法树 · 已悟 4/12", 15, Color(Kit.GOLD.r, Kit.GOLD.g, Kit.GOLD.b, 0.7))
	_tree_cap.position = Vector2(44, 774)
	_tree_cap.size = Vector2(400, 24)
	add_child(_tree_cap)

	var scroll := ScrollContainer.new()
	_scroll = scroll
	scroll.position = Vector2(40, 802)
	scroll.size = Vector2(640, 284)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)

	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 8)
	scroll.add_child(_list)


func StyleNull(b: Button) -> void:
	var empty := StyleBoxEmpty.new()
	for s in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(s, empty)


func _rebuild_list() -> void:
	for c in _list.get_children():
		c.queue_free()
	_rows.clear()
	for u in game.UPGRADES:
		_rows.append(_make_row(u))


func _make_row(def: Dictionary) -> Dictionary:
	var id := str(def["id"])
	var unlocked: bool = game.technique_unlocked(def)

	var btn := Kit.flat_button(640, 92)
	btn.custom_minimum_size = Vector2(640, 92)
	btn.pivot_offset = Vector2(320, 46)
	_list.add_child(btn)

	var hb := HBoxContainer.new()
	hb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hb.offset_left = 18
	hb.offset_right = -18
	hb.offset_top = 10
	hb.offset_bottom = -10
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(hb)

	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	left.add_theme_constant_override("separation", 2)
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(left)

	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_theme_constant_override("separation", 8)
	left.add_child(top)

	var name_l := Kit.label(str(def["name"]), 22, Kit.GOLD if unlocked else Color(Kit.DIM.r, Kit.DIM.g, Kit.DIM.b, 0.45))
	top.add_child(name_l)

	var lvl := Kit.label("", 14, Color(Kit.DIM.r, Kit.DIM.g, Kit.DIM.b, 0.7))
	lvl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(lvl)

	var desc := Kit.label(str(def["desc"]), 15, Color(Kit.DIM.r, Kit.DIM.g, Kit.DIM.b, 0.8))
	left.add_child(desc)

	var cost := Kit.label("", 20, Kit.GOLD_HI)
	cost.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(cost)

	if unlocked:
		btn.pressed.connect(_try_buy.bind(id, btn))
	else:
		btn.disabled = true

	var row := {"id": id, "btn": btn, "name": name_l, "lvl": lvl, "cost": cost, "ok": true}
	if unlocked:
		_style_row(row, true)
	return row


func _style_row(row: Dictionary, ok: bool) -> void:
	var btn: Button = row["btn"]
	var bg := Color(0.05, 0.09, 0.12, 0.88) if ok else Color(0.035, 0.055, 0.075, 0.72)
	var border := Color(Kit.GOLD.r, Kit.GOLD.g, Kit.GOLD.b, 0.35) if ok else Color(0.28, 0.36, 0.44, 0.22)
	var normal := Kit.panel(bg, border, 1, 12, 6 if ok else 0)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", normal)
	btn.add_theme_stylebox_override("pressed",
		Kit.panel(Color(0.09, 0.14, 0.18, 0.94), border, 1, 12, 0))
	row["ok"] = ok


func _style_break(ready: bool) -> void:
	var bg := Color(0.46, 0.32, 0.12, 0.42) if ready else Color(0.04, 0.07, 0.10, 0.55)
	var border := Color(Kit.GOLD.r, Kit.GOLD.g, Kit.GOLD.b, 0.92) if ready else Color(0.32, 0.42, 0.50, 0.30)
	var sb := Kit.panel(bg, border, 2 if ready else 1, 16, 14 if ready else 0)
	break_btn.add_theme_stylebox_override("normal", sb)
	break_btn.add_theme_stylebox_override("hover", sb)
	break_btn.add_theme_stylebox_override("pressed",
		Kit.panel(Color(bg.r, bg.g, bg.b, minf(bg.a * 1.6, 1.0)), border, 2, 16, 0))


func refresh() -> void:
	if not is_visible_in_tree():
		return
	var rm: Dictionary = game.realms()[game.realm]
	var shown_lv := mini(game.sub + 1, game.SUB_MAX)
	var lv_suffix := " · 圆满" if game.stage_full() else ""
	realm_label.text = "%s · %d 层%s" % [str(rm["title"]), shown_lv, lv_suffix]
	sub_label.text = str(rm["sub"])
	qi_label.text = Fmt.num(game.qi)
	rate_label.text = "每秒 +%s 灵气" % Fmt.num(game.rate())
	if game.life_boost > 0.0:
		rate_label.text += "  ·  开窍 ×2 剩 %.0fs" % game.life_boost
		rate_label.add_theme_color_override("font_color", Kit.JADE)
	if game.burst_time > 0.0:
		rate_label.text += "  ·  喷发 ×5 剩 %.0fs" % game.burst_time
		rate_label.add_theme_color_override("font_color", Kit.GOLD_HI)

	var maxed: bool = game.maxed()
	var progress := 1.0 if maxed else clampf(game.qi / maxf(game.realm_need(), 1.0), 0.0, 1.0)
	bar_fill.size.x = 540.0 * progress
	bar_fill.color = Color(0.98, 0.84, 0.55, 0.9) if not maxed else Color(0.55, 1.0, 0.9, 0.6)

	var unlocked_n := 0
	for u in game.UPGRADES:
		if game.technique_unlocked(u):
			unlocked_n += 1
	if unlocked_n != _sig:
		_sig = unlocked_n
		_rebuild_list()
	if _tree_cap:
		_tree_cap.text = "功法树 · 已悟 %d/%d" % [unlocked_n, game.UPGRADES.size()]

	for row in _rows:
		var id: String = row["id"]
		var def := {}
		for u in game.UPGRADES:
			if str(u["id"]) == id:
				def = u
				break
		if not game.technique_unlocked(def):
			row["name"].text = "？？？"
			row["lvl"].text = "第 %d 步解锁" % int(def["unlock"])
			row["cost"].text = "未悟"
			row["cost"].add_theme_color_override("font_color", Color(Kit.DIM.r, Kit.DIM.g, Kit.DIM.b, 0.5))
			continue
		var lv: int = int(game.levels.get(id, 0))
		var cap: int = game.max_level(def)
		var cost: float = game.cost_of(id)
		var at_cap := lv >= cap
		var ok: bool = (not at_cap) and game.qi >= cost
		row["lvl"].text = "第 %d/%d 重" % [lv, cap]
		if at_cap:
			row["cost"].text = "已满"
			row["cost"].add_theme_color_override("font_color", Color(Kit.JADE.r, Kit.JADE.g, Kit.JADE.b, 0.85))
		else:
			row["cost"].text = Fmt.num(cost)
			row["cost"].add_theme_color_override("font_color",
				Kit.GOLD_HI if ok else Color(Kit.DIM.r, Kit.DIM.g, Kit.DIM.b, 0.6))
		if ok != row["ok"]:
			_style_row(row, ok)

	if game.maxed():
		if game.can_ascend():
			break_label.text = "飞升上界"
			break_hint.text = "九世轮回圆满 · 成就真仙"
		elif game.ascended and game.realm >= game.realms().size() - 1:
			break_label.text = "已至%s圆满" % game.realm_title(game.realm)
			break_hint.text = "仙界之巅 · 再无更高境界"
		else:
			break_label.text = "已至飞升圆满"
			var parts: Array = []
			if game.rebirths < 9:
				parts.append("九世轮回（%d/9）" % game.rebirths)
			if game.artifacts.size() < game.TONGTIAN.size():
				parts.append("通天路全通（%d/%d）" % [game.artifacts.size(), game.TONGTIAN.size()])
			break_hint.text = "飞升上界需 " + " · ".join(parts)
	elif game.stage_full():
		break_label.text = "大境界突破 · %s" % game.realm_name(game.realm + 1)
		break_hint.text = "%s 灵气 + %s 灵石" % [Fmt.num(game.stage_need()), Fmt.num(game.stage_stone_cost())]
	else:
		break_label.text = "突破 · 第 %d 层" % mini(game.sub + 2, 10)
		break_hint.text = "需 %s 灵气" % Fmt.num(game.step_need())

	var ready: bool = game.can_break()
	if ready != _break_ready:
		_break_ready = ready
		_style_break(ready)
		break_label.add_theme_color_override("font_color",
			Kit.GOLD_HI if ready else Color(Kit.DIM.r, Kit.DIM.g, Kit.DIM.b, 0.85))
		if ready:
			_start_pulse()
		else:
			_stop_pulse()


func _start_pulse() -> void:
	if _pulse:
		return
	_pulse = create_tween().set_loops()
	_pulse.tween_property(break_btn, "scale", Vector2(1.012, 1.012), 0.9).set_trans(Tween.TRANS_SINE)
	_pulse.tween_property(break_btn, "scale", Vector2(1.0, 1.0), 0.9).set_trans(Tween.TRANS_SINE)


func _stop_pulse() -> void:
	if _pulse:
		_pulse.kill()
		_pulse = null
	break_btn.scale = Vector2(1, 1)


func _spawn_orb() -> void:
	if _orb and is_instance_valid(_orb):
		return
	var size := 96.0
	_orb = Panel.new()
	_orb.size = Vector2(size, size)
	_orb.pivot_offset = Vector2(size * 0.5, size * 0.5)
	_orb.position = Vector2(randf_range(250, 420), randf_range(390, 560))
	var sb := Kit.panel(Color(0.95, 0.82, 0.45, 0.35), Color(Kit.GOLD_HI.r, Kit.GOLD_HI.g, Kit.GOLD_HI.b, 0.95), 3, int(size * 0.5), 24)
	_orb.add_theme_stylebox_override("panel", sb)
	_orb.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_orb)

	var core := Kit.glow("灵", 40, Kit.GOLD_HI, 8)
	core.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	core.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	core.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_orb.add_child(core)

	_orb.gui_input.connect(func(e: InputEvent) -> void:
		var pressed := false
		if e is InputEventScreenTouch:
			pressed = e.pressed
		elif e is InputEventMouseButton:
			pressed = e.pressed and e.button_index == MOUSE_BUTTON_LEFT
		if pressed:
			game.activate_burst())

	_orb_tween = create_tween().set_loops()
	_orb_tween.tween_property(_orb, "scale", Vector2(1.12, 1.12), 0.55).set_trans(Tween.TRANS_SINE)
	_orb_tween.tween_property(_orb, "scale", Vector2(0.95, 0.95), 0.55).set_trans(Tween.TRANS_SINE)

	# 20 秒不点就消失
	var t2 := create_tween()
	t2.tween_interval(20.0)
	t2.tween_callback(_clear_orb)


func _clear_orb() -> void:
	if _orb and is_instance_valid(_orb):
		_orb.queue_free()
	_orb = null
	if _orb_tween:
		_orb_tween.kill()
		_orb_tween = null


func _on_burst() -> void:
	_clear_orb()
	var fl := ColorRect.new()
	fl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fl.color = Color(1.0, 0.9, 0.6, 0.0)
	fl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fl)
	var ft := create_tween()
	ft.tween_property(fl, "color", Color(1.0, 0.9, 0.6, 0.35), 0.12)
	ft.tween_property(fl, "color", Color(1.0, 0.9, 0.6, 0.0), 0.5)
	ft.tween_callback(fl.queue_free)

	var l := Kit.glow("灵 气 喷 发 ×5", 36, Kit.GOLD_HI, 10)
	l.position = Vector2(40, 300)
	l.size = Vector2(640, 60)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.modulate.a = 0.0
	add_child(l)
	var tw := create_tween()
	tw.tween_property(l, "modulate:a", 1.0, 0.15)
	tw.tween_interval(0.9)
	tw.tween_property(l, "modulate:a", 0.0, 0.5)
	tw.tween_callback(l.queue_free)


func _toggle_many() -> void:
	buy_many = not buy_many
	var ml: Label = _many_btn.get_meta("label")
	ml.text = "连续购买 ×10：%s" % ("开" if buy_many else "关")
	ml.add_theme_color_override("font_color", Kit.JADE if buy_many else Color(Kit.DIM.r, Kit.DIM.g, Kit.DIM.b, 0.9))
	Kit.style_button(_many_btn, Kit.JADE, buy_many)


func _try_buy(id: String, btn: Button) -> void:
	if buy_many:
		var n := 0
		while n < 10 and game.buy(id):
			n += 1
		if n > 0:
			var tw0 := create_tween()
			tw0.tween_property(btn, "scale", Vector2(1.03, 1.03), 0.06)
			tw0.tween_property(btn, "scale", Vector2(1.0, 1.0), 0.16)
			_toast("×%d" % n)
			return
	if game.buy(id):
		var tw := create_tween()
		tw.tween_property(btn, "scale", Vector2(1.02, 1.02), 0.06)
		tw.tween_property(btn, "scale", Vector2(1.0, 1.0), 0.16)
	else:
		_toast("灵气不足")


func _try_break() -> void:
	if game.maxed() and game.can_ascend():
		if game.ascend():
			_toast("飞升上界 · 真仙")
		return
	if not game.do_break():
		if game.maxed():
			_toast("需 9 世轮回")
		elif game.stage_full():
			_toast("灵气或灵石不足")
		else:
			_toast("灵气不足")


func _on_tap() -> void:
	var gain: float = game.tap_gain()
	if gain <= 0.0:
		return
	if game._avatar:
		game._avatar.pulse()
	var l := Kit.label("+%s" % Fmt.num(gain), 22, Kit.JADE)
	l.position = Vector2(300 + randf_range(-40, 40), 480 + randf_range(-20, 20))
	l.size = Vector2(160, 32)
	add_child(l)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(l, "position:y", l.position.y - 70.0, 0.9)
	tw.tween_property(l, "modulate:a", 0.0, 0.9)
	tw.chain().tween_callback(l.queue_free)


func _toast(text: String) -> void:
	var p := get_parent()
	if p and p.has_method("toast"):
		p.toast(text)

func _input(event: InputEvent) -> void:
	if not visible or _scroll == null:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_drag_start = event.position
			_dragging = false
		elif _dragging:
			_dragging = false
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		if not _scroll.get_global_rect().has_point(_drag_start):
			return
		if absf(event.relative.y) > 0.4 or _dragging:
			_dragging = true
			_scroll.scroll_vertical = int(_scroll.scroll_vertical - event.relative.y)
			get_viewport().set_input_as_handled()
