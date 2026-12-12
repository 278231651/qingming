extends Control
## 通天路：每一世开一段，十段尽处见上界

const Kit = preload("res://scripts/ui_kit.gd")
const Fmt = preload("res://scripts/fmt.gd")

var game
var list: VBoxContainer
var count_label: Label
var set_label: Label
var _sig := ""
var _scroll: ScrollContainer
var _battle: Control
var _in_battle := false
var _player: TextureRect
var _boss: TextureRect
var _hp_fill: ColorRect
var _shield_fill: ColorRect
var _name_l: Label
var _timer_l: Label
var _hp_l: Label
var _hp_disp := 1.0
var _skill_btns: Array = []
var _skill_labels: Array = []
var _auto_btn: Button
var _shake := 0.0
var _drag_start := Vector2.ZERO
var _dragging := false


func setup(g) -> void:
	game = g
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_PASS
	_build()
	game.changed.connect(refresh)
	game.hit_dealt.connect(_on_hit)
	refresh()


func _build() -> void:
	var title := Kit.glow("通天路", 38, Kit.GOLD_HI, 9)
	title.position = Vector2(40, 36)
	title.size = Vector2(260, 50)
	add_child(title)

	count_label = Kit.label("神器 0/10", 22, Kit.PURPLE)
	count_label.position = Vector2(440, 46)
	count_label.size = Vector2(240, 30)
	count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(count_label)

	set_label = Kit.label("", 15, Color(Kit.GOLD.r, Kit.GOLD.g, Kit.GOLD.b, 0.8))
	set_label.position = Vector2(40, 96)
	set_label.size = Vector2(640, 26)
	add_child(set_label)

	_build_battle()

	_scroll = ScrollContainer.new()
	_scroll.position = Vector2(40, 136)
	_scroll.size = Vector2(640, 930)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)

	list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 10)
	_scroll.add_child(list)


func _build_battle() -> void:
	_battle = Control.new()
	_battle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_battle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_battle.visible = false
	add_child(_battle)

	var panel := PanelContainer.new()
	panel.position = Vector2(40, 150)
	panel.custom_minimum_size = Vector2(640, 300)
	panel.add_theme_stylebox_override("panel",
		Kit.panel(Color(0.03, 0.05, 0.07, 0.55), Color(Kit.PURPLE.r, Kit.PURPLE.g, Kit.PURPLE.b, 0.3), 1, 18, 10))
	_battle.add_child(panel)

	_player = TextureRect.new()
	_player.position = Vector2(96, 268)
	_player.size = Vector2(170, 170)
	_player.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_player.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_player.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_player.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_battle.add_child(_player)

	_boss = TextureRect.new()
	_boss.position = Vector2(380, 250)
	_boss.size = Vector2(220, 190)
	_boss.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_boss.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_boss.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_boss.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_battle.add_child(_boss)

	var bar_bg := ColorRect.new()
	bar_bg.position = Vector2(56, 486)
	bar_bg.size = Vector2(600, 12)
	bar_bg.color = Color(1, 1, 1, 0.10)
	_battle.add_child(bar_bg)

	_hp_fill = ColorRect.new()
	_hp_fill.position = Vector2(56, 486)
	_hp_fill.size = Vector2(600, 12)
	_hp_fill.color = Color(0.86, 0.28, 0.32, 0.95)
	_battle.add_child(_hp_fill)

	var sh_bg := ColorRect.new()
	sh_bg.position = Vector2(56, 472)
	sh_bg.size = Vector2(600, 10)
	sh_bg.color = Color(1, 1, 1, 0.08)
	_battle.add_child(sh_bg)

	_shield_fill = ColorRect.new()
	_shield_fill.position = Vector2(56, 472)
	_shield_fill.size = Vector2(600, 10)
	_shield_fill.color = Color(0.45, 0.85, 1.0, 0.95)
	_battle.add_child(_shield_fill)

	_name_l = Kit.label("", 24, Kit.GOLD_HI)
	_name_l.position = Vector2(56, 438)
	_name_l.size = Vector2(420, 32)
	_battle.add_child(_name_l)

	_timer_l = Kit.label("", 18, Color(Kit.DIM.r, Kit.DIM.g, Kit.DIM.b, 0.9))
	_timer_l.position = Vector2(470, 442)
	_timer_l.size = Vector2(186, 26)
	_timer_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_battle.add_child(_timer_l)

	_hp_l = Kit.label("", 15, Color(Kit.DIM.r, Kit.DIM.g, Kit.DIM.b, 0.85))
	_hp_l.position = Vector2(56, 502)
	_hp_l.size = Vector2(600, 24)
	_battle.add_child(_hp_l)

	var tip := Kit.label("战斗与秘境共用同一套数值与技能，点技能可手动释放", 14,
		Color(Kit.DIM.r, Kit.DIM.g, Kit.DIM.b, 0.65))
	tip.position = Vector2(56, 536)
	tip.size = Vector2(600, 22)
	_battle.add_child(tip)

	for i in game.SKILLS.size():
		var sk: Dictionary = game.SKILLS[i]
		var b := Button.new()
		b.position = Vector2(56 + i * 206, 556)
		b.size = Vector2(190, 88)
		b.focus_mode = Control.FOCUS_NONE
		var gold := Color(Kit.GOLD.r, Kit.GOLD.g, Kit.GOLD.b, 0.6)
		b.add_theme_stylebox_override("normal",
			Kit.panel(Color(0.06, 0.05, 0.03, 0.92), gold, 1, 12, 6))
		b.add_theme_stylebox_override("hover",
			Kit.panel(Color(0.12, 0.10, 0.05, 0.95), Kit.GOLD_HI, 1, 12, 6))
		b.add_theme_stylebox_override("pressed",
			Kit.panel(Color(0.2, 0.16, 0.08, 0.95), Kit.GOLD_HI, 2, 12, 6))
		var lb := Kit.label(str(sk["name"]), 20, Kit.GOLD_HI)
		lb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		lb.offset_top = 10
		lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.add_child(lb)
		var cl := Kit.label("", 14, Color(Kit.DIM.r, Kit.DIM.g, Kit.DIM.b, 0.85))
		cl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		cl.offset_top = 44
		cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.add_child(cl)
		var sid := str(sk["id"])
		b.pressed.connect(func() -> void:
			if game.tt_mode:
				game.cast_skill(sid))
		_battle.add_child(b)
		_skill_btns.append(b)
		_skill_labels.append({"main": lb, "cd": cl, "id": sid})

	_auto_btn = Button.new()
	_auto_btn.position = Vector2(56, 660)
	_auto_btn.size = Vector2(200, 40)
	_auto_btn.focus_mode = Control.FOCUS_NONE
	Kit.style_button(_auto_btn, Kit.JADE, true)
	var al := Kit.label("", 15, Kit.JADE)
	al.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	al.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	al.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_auto_btn.add_child(al)
	_auto_btn.set_meta("label", al)
	_auto_btn.pressed.connect(func() -> void:
		game.auto_skill = not game.auto_skill
		al.text = "自动施放：%s" % ("开" if game.auto_skill else "关")
		game.changed.emit())
	_battle.add_child(_auto_btn)
	al.text = "自动施放：%s" % ("开" if game.auto_skill else "关")

	var quit_btn := Button.new()
	quit_btn.position = Vector2(500, 150)
	quit_btn.size = Vector2(150, 40)
	quit_btn.focus_mode = Control.FOCUS_NONE
	quit_btn.add_theme_stylebox_override("normal",
		Kit.panel(Color(0.10, 0.06, 0.06, 0.9), Color(0.9, 0.5, 0.5, 0.5), 1, 10, 4))
	quit_btn.add_theme_stylebox_override("hover",
		Kit.panel(Color(0.18, 0.09, 0.09, 0.95), Color(0.95, 0.6, 0.6, 0.9), 1, 10, 4))
	quit_btn.add_theme_stylebox_override("pressed",
		Kit.panel(Color(0.24, 0.12, 0.12, 0.95), Color(1, 0.7, 0.7, 1), 1, 10, 4))
	var ql := Kit.label("认输退出", 16, Color(1, 0.7, 0.65))
	ql.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ql.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ql.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	quit_btn.add_child(ql)
	quit_btn.pressed.connect(func() -> void:
		if game.tt_mode:
			game.end_tongtian(false)
			_sig = ""
			refresh())
	_battle.add_child(quit_btn)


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


func _toast(text: String) -> void:
	var p = get_parent()
	if p and p.has_method("toast"):
		p.toast(text)


func _outfit() -> String:
	if game.realm <= 2:
		return "player"
	if game.realm <= 5:
		return "white"
	return "purple"


func _on_hit(dmg: float, crit: bool, _mult: float) -> void:
	if not game.tt_mode or _boss == null:
		return
	var l := Kit.glow("%s%s" % ["暴击 " if crit else "", Fmt.num(dmg)],
		26 if crit else 20, Kit.GOLD_HI if crit else Kit.PAPER, 6)
	l.position = Vector2(_boss.position.x + randf_range(-20, 40), _boss.position.y + 40)
	l.size = Vector2(200, 30)
	add_child(l)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(l, "position:y", l.position.y - 46.0, 0.7)
	tw.tween_property(l, "modulate:a", 0.0, 0.7)
	tw.chain().tween_callback(l.queue_free)
	_shake = 0.16
	if _player:
		_player.texture = load("res://assets/sprites/%s_attack.png" % _outfit())


func _process(delta: float) -> void:
	if not _in_battle or _hp_fill == null:
		return
	var target: float = clampf(game.enemy_hp / maxf(game.enemy_max, 1.0), 0.0, 1.0)
	_hp_disp = lerpf(_hp_disp, target, 1.0 - exp(-delta * 12.0))
	_hp_fill.size.x = 600.0 * _hp_disp
	_shield_fill.size.x = 600.0 * clampf(game.shield / maxf(game.shield_max, 1.0), 0.0, 1.0)
	_timer_l.text = "剩 %.1fs" % game.battle_left()
	for row in _skill_labels:
		var sid: String = row["id"]
		var cd := float(game.skill_cd.get(sid, 0.0))
		if cd > 0.0:
			row["cd"].text = "冷却 %.1f" % cd
			row["main"].add_theme_color_override("font_color", Color(Kit.DIM.r, Kit.DIM.g, Kit.DIM.b, 0.75))
		else:
			row["cd"].text = "点此释放"
			row["main"].add_theme_color_override("font_color", Kit.GOLD_HI)
	_hp_l.text = "%s / %s" % [Fmt.num(game.enemy_hp), Fmt.num(game.enemy_max)]
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - delta)
		_boss.position.x = 380.0 + sin(_shake * 90.0) * 6.0 * (_shake / 0.16)
	else:
		_boss.position.x = 380.0
	if _player and _player.texture != null and _player.texture.resource_path.find("attack") >= 0:
		_player.position.x = 96.0 + 26.0 * clampf(_shake / 0.16, 0.0, 1.0)
	else:
		_player.position.x = 96.0


func refresh() -> void:
	if not is_visible_in_tree():
		return
	var in_battle: bool = game.tt_mode
	if in_battle != _in_battle:
		_in_battle = in_battle
		_battle.visible = in_battle
		_scroll.visible = not in_battle
		count_label.visible = not in_battle
		set_label.visible = not in_battle
		if in_battle:
			_hp_disp = 1.0
			_boss.texture = load("res://assets/sprites/%s.png" % game.enemy_sprite()) if ResourceLoader.exists("res://assets/sprites/%s.png" % game.enemy_sprite()) else null
			_player.texture = load("res://assets/sprites/%s_idle.png" % _outfit())
			_name_l.text = game.enemy_name()
		else:
			_player.texture = load("res://assets/sprites/%s_idle.png" % _outfit())
	if in_battle:
		_name_l.text = game.enemy_name()
		_sig = ""
		return

	count_label.text = "神器 %d/10" % game.artifacts.size()
	var n: int = game.artifact_set_count()
	set_label.text = "套装：3 件 +30%% · 5 件 +60%% · 10 件 +150%%　（当前 %d 件，+%d%%）" % [
		n, int(game.artifact_set_bonus() * 100.0)]

	var sig := "%d|%s|%d" % [game.rebirths, str(game.artifacts), int(game.attack())]
	if sig == _sig:
		return
	_sig = sig

	for c in list.get_children():
		c.queue_free()

	var limit: int = game.tongtian_limit()
	for row in game.TONGTIAN:
		var stage: int = int(row["stage"])
		var owned: bool = game.artifacts.has(stage)
		var unlocked: bool = stage <= limit
		var need: float = game.tongtian_power(stage)
		var can: bool = unlocked and not owned and game.attack() >= need

		var panel := PanelContainer.new()
		panel.custom_minimum_size = Vector2(640, 108)
		panel.add_theme_stylebox_override("panel",
			Kit.panel(Color(0.05, 0.07, 0.10, 0.9),
				Color(Kit.PURPLE.r, Kit.PURPLE.g, Kit.PURPLE.b, 0.35 if unlocked else 0.15), 1, 14, 6))
		list.add_child(panel)

		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 14)
		panel.add_child(hb)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.alignment = BoxContainer.ALIGNMENT_CENTER
		info.add_theme_constant_override("separation", 3)
		hb.add_child(info)

		var head := HBoxContainer.new()
		head.add_theme_constant_override("separation", 8)
		info.add_child(head)

		var name_col := Kit.PURPLE if owned else (Kit.GOLD_HI if unlocked else Color(Kit.DIM.r, Kit.DIM.g, Kit.DIM.b, 0.45))
		var nl := Kit.label("第 %d 段 · %s" % [stage, str(row["boss"])], 22, name_col)
		head.add_child(nl)

		var req := ""
		if owned:
			req = "已得 · 神器「%s」" % str(row["art"])
		elif not unlocked:
			req = "需 %d 世轮回开启" % stage
		else:
			req = "需战力 %s（当前 %s） · 气血 %s" % [Fmt.num(need), Fmt.num(game.attack()), Fmt.num(game.tongtian_hp(stage))]
		var rl := Kit.label(req, 15, Color(Kit.DIM.r, Kit.DIM.g, Kit.DIM.b, 0.8))
		info.add_child(rl)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(112, 66)
		btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		btn.focus_mode = Control.FOCUS_NONE
		var label := "挑战" if (unlocked and not owned) else ("已得" if owned else "未开")
		var bc := Kit.GOLD_HI if can else Color(Kit.DIM.r, Kit.DIM.g, Kit.DIM.b, 0.6)
		btn.add_theme_stylebox_override("normal",
			Kit.panel(Color(0.08, 0.07, 0.05, 0.9), Color(bc.r, bc.g, bc.b, 0.45), 2, 14, 6))
		btn.add_theme_stylebox_override("hover",
			Kit.panel(Color(0.14, 0.11, 0.06, 0.95), Color(bc.r, bc.g, bc.b, 0.9), 2, 14, 6))
		btn.add_theme_stylebox_override("pressed",
			Kit.panel(Color(0.2, 0.16, 0.08, 0.95), bc, 2, 14, 6))
		var bl := Kit.label(label, 18, bc)
		bl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		bl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		bl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		btn.add_child(bl)
		if unlocked and not owned:
			btn.pressed.connect(_on_challenge.bind(stage))
		else:
			btn.disabled = true
		hb.add_child(btn)


func _on_challenge(stage: int) -> void:
	if game.attack() < game.tongtian_power(stage):
		_toast("战力不足，需 %s" % Fmt.num(game.tongtian_power(stage)))
		return
	if game.start_tongtian(stage):
		_sig = ""
		refresh()
