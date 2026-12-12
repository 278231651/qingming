extends Control
## 秘境页：像素战斗舞台 + 五行 / 暴击 / 主动技 / 限时

const Kit = preload("res://scripts/ui_kit.gd")
const Fmt = preload("res://scripts/fmt.gd")

const SKILL_W := 206.0
const SKILL_H := 92.0
const GROUND_Y := 430.0

var game
var stone_label: Label
var floor_label: Label
var enemy_label: Label
var elem_label: Label
var hp_fill: ColorRect
var shield_bg: ColorRect
var _hp_target := 1.0
var _shield_target := 1.0
var _hp_disp := 1.0
var _shield_disp := 1.0
var _last_max := 0.0
var _last_shield_max := 0.0
var shield_fill: ColorRect
var hp_label: Label
var time_label: Label
var boss_label: Label
var dps_label: Label
var crit_label: Label
var power_label: Label
var stone_rate_label: Label
var auto_btn: Button
var rec_stone: Label
var rec_kill: Label
var rec_floor: Label
var _skill_ui := {}
var _skill_cache := {}
var _slash: AnimatedSprite2D
var _sparks: Array = []
var _player: AnimatedSprite2D
var PLAYER_S := 1.7
var _monster: TextureRect
var _combo_label: Label
var _combo := 0
var _combo_timer := 0.0
var _idle := 0.0
var _monster_key := ""
var _outfit := ""
var _bg: TextureRect
var _veil: ColorRect
var _chapter := -1
var _rec_cap: Label
var _was_tt := false
var _tt_quit: Button
var _casting := false
var _mon_atk_cd := 2.6

const MONSTERS := ["fox", "shanxiao", "xuanshe", "yinkui", "jiaolong"]
var _busy := false


func setup(g) -> void:
	game = g
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_PASS
	_build()
	game.changed.connect(refresh)
	game.hit_dealt.connect(_on_hit)
	game.enemy_killed.connect(_on_kill)
	game.boss_event.connect(_on_boss_event)
	game.chapter_cleared.connect(_on_chapter_clear)
	var quit_btn := Kit.flat_button(104, 36)
	_tt_quit = quit_btn
	quit_btn.position = Vector2(566, 118)
	quit_btn.size = Vector2(104, 36)
	Kit.style_button(quit_btn, Kit.DIM, false)
	var ql := Kit.label("认输退出", 14, Kit.DIM)
	ql.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ql.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ql.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	quit_btn.add_child(ql)
	quit_btn.visible = false
	quit_btn.pressed.connect(func() -> void:
		if game.tt_mode:
			game.end_tongtian(false))
	add_child(quit_btn)
	refresh()


func _build() -> void:
	_bg = TextureRect.new()
	_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg.texture = load("res://assets/bg_valley.png")
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg)

	_veil = ColorRect.new()
	_veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_veil.color = Color(0.02, 0.035, 0.05, 0.55)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_veil)

	var title := Kit.glow("秘境", 40, Kit.GOLD_HI, 10)
	title.position = Vector2(40, 36)
	title.size = Vector2(300, 54)
	add_child(title)

	stone_label = Kit.label("灵石 0", 26, Kit.JADE)
	stone_label.position = Vector2(400, 48)
	stone_label.size = Vector2(280, 34)
	stone_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(stone_label)

	floor_label = Kit.label("第 1 层", 40, Kit.PAPER)
	floor_label.position = Vector2(40, 96)
	floor_label.size = Vector2(640, 52)
	add_child(floor_label)

	# —— 战斗舞台 ——
	var stage := Panel.new()
	stage.position = Vector2(40, 162)
	stage.size = Vector2(640, 292)
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_theme_stylebox_override("panel",
		Kit.panel(Color(0.03, 0.05, 0.07, 0.72), Color(Kit.GOLD.r, Kit.GOLD.g, Kit.GOLD.b, 0.16), 1, 16, 10))
	add_child(stage)

	var ground := ColorRect.new()
	ground.position = Vector2(70, GROUND_Y)
	ground.size = Vector2(580, 2)
	ground.color = Color(Kit.JADE.r, Kit.JADE.g, Kit.JADE.b, 0.18)
	ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ground)

	var glow := ColorRect.new()
	glow.position = Vector2(70, GROUND_Y + 2)
	glow.size = Vector2(580, 26)
	glow.color = Color(Kit.JADE.r, Kit.JADE.g, Kit.JADE.b, 0.05)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(glow)

	for sx in [150.0, 470.0]:
		var sh := Panel.new()
		sh.position = Vector2(sx - 42.0, GROUND_Y - 10.0)
		sh.size = Vector2(84, 20)
		sh.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var shs := StyleBoxFlat.new()
		shs.bg_color = Color(0.0, 0.0, 0.0, 0.42)
		shs.set_corner_radius_all(10)
		sh.add_theme_stylebox_override("panel", shs)
		add_child(sh)

	_player = _make_player()
	add_child(_player)

	_monster = TextureRect.new()
	_monster.position = Vector2(390, GROUND_Y - 156)
	_monster.size = Vector2(200, 156)
	_monster.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_monster.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_monster.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_monster.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_monster)

	_combo_label = Kit.glow("", 22, Kit.GOLD_HI, 6)
	_combo_label.position = Vector2(420, 176)
	_combo_label.size = Vector2(236, 30)
	_combo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_combo_label.modulate.a = 0.0
	add_child(_combo_label)

	_slash = _make_anim("res://assets/fx/slash.png", 64, 6, 16.0, Vector2(340, 340), 2.4)
	for i in 3:
		_sparks.append(_make_anim("res://assets/fx/spark.png", 32, 5, 18.0, Vector2(380, 340), 2.0))

	# —— 妖物信息 ——
	enemy_label = Kit.glow("山魈", 26, Color(0.98, 0.78, 0.72, 1.0), 7)
	enemy_label.position = Vector2(56, 462)
	enemy_label.size = Vector2(400, 36)
	add_child(enemy_label)

	time_label = Kit.label("剩 20.0s", 17, Kit.PAPER)
	time_label.position = Vector2(470, 466)
	time_label.size = Vector2(190, 26)
	time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(time_label)

	shield_bg = ColorRect.new()
	shield_bg.position = Vector2(56, 488)
	shield_bg.size = Vector2(600, 10)
	shield_bg.color = Color(1, 1, 1, 0.10)
	shield_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shield_bg.visible = false
	add_child(shield_bg)

	shield_fill = ColorRect.new()
	shield_fill.position = Vector2(56, 488)
	shield_fill.size = Vector2(600, 10)
	shield_fill.color = Color(0.45, 0.85, 1.0, 0.95)
	shield_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shield_fill.visible = false
	add_child(shield_fill)

	var hp_bg := ColorRect.new()
	hp_bg.position = Vector2(56, 502)
	hp_bg.size = Vector2(600, 12)
	hp_bg.color = Color(1, 1, 1, 0.10)
	hp_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hp_bg)

	hp_fill = ColorRect.new()
	hp_fill.position = Vector2(56, 502)
	hp_fill.size = Vector2(600, 12)
	hp_fill.color = Color(0.92, 0.42, 0.42, 0.95)
	hp_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hp_fill)

	hp_label = Kit.label("", 15, Color(Kit.PAPER.r, Kit.PAPER.g, Kit.PAPER.b, 0.85))
	hp_label.position = Vector2(56, 518)
	hp_label.size = Vector2(300, 22)
	add_child(hp_label)

	elem_label = Kit.label("", 16, Color(Kit.DIM.r, Kit.DIM.g, Kit.DIM.b, 0.9))
	elem_label.position = Vector2(300, 518)
	elem_label.size = Vector2(356, 24)
	elem_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(elem_label)

	boss_label = Kit.glow("", 16, Kit.RED, 6)
	boss_label.position = Vector2(56, 542)
	boss_label.size = Vector2(600, 24)
	boss_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(boss_label)

	# —— 数据条 ——
	var stats := PanelContainer.new()
	stats.position = Vector2(40, 576)
	stats.custom_minimum_size = Vector2(640, 96)
	stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stats.add_theme_stylebox_override("panel",
		Kit.panel(Color(0.04, 0.07, 0.10, 0.86), Color(Kit.JADE.r, Kit.JADE.g, Kit.JADE.b, 0.22), 1, 14, 8))
	add_child(stats)

	var hb := HBoxContainer.new()
	hb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stats.add_child(hb)

	var c1 := _stat_col("战力", "0")
	power_label = c1[1]
	hb.add_child(c1[0])
	var c2 := _stat_col("暴击率", "5%")
	crit_label = c2[1]
	hb.add_child(c2[0])
	var c3 := _stat_col("每秒伤害", "0")
	dps_label = c3[1]
	hb.add_child(c3[0])
	var c4 := _stat_col("每层灵石", "+0")
	stone_rate_label = c4[1]
	hb.add_child(c4[0])

	# —— 技能栏 ——
	for i in game.SKILLS.size():
		var sk: Dictionary = game.SKILLS[i]
		var x := 40.0 + float(i) * (SKILL_W + 11.0)
		_skill_ui[str(sk["id"])] = _make_skill_button(sk, Vector2(x, 686.0))

	auto_btn = Kit.flat_button(190, 40)
	auto_btn.position = Vector2(40, 790)
	auto_btn.size = Vector2(190, 40)
	Kit.style_button(auto_btn, Kit.JADE, true)
	var al := Kit.label("自动施放：开", 16, Kit.JADE)
	al.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	al.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	al.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	auto_btn.add_child(al)
	auto_btn.set_meta("label", al)
	auto_btn.pressed.connect(func() -> void:
		game.auto_skill = not game.auto_skill
		_refresh_auto())
	add_child(auto_btn)

	var tip := Kit.glow("五行相克 ×1.3 · 被克 ×0.8 · 点技能可手动释放 / 打断蓄力", 15,
		Color(Kit.DIM.r, Kit.DIM.g, Kit.DIM.b, 0.8), 6)
	tip.position = Vector2(236, 798)
	tip.size = Vector2(444, 22)
	add_child(tip)

	_build_record()


func _outfit_for_realm(r: int) -> String:
	if r <= 2:
		return "player"
	elif r <= 5:
		return "white"
	return "purple"


func _set_outfit(name: String) -> void:
	if name == _outfit or _player == null:
		return
	_outfit = name
	var sf := SpriteFrames.new()
	if sf.has_animation("default"):
		sf.remove_animation("default")
	sf.add_animation("idle")
	sf.set_animation_loop("idle", true)
	sf.set_animation_speed("idle", 2.0)
	sf.add_frame("idle", load("res://assets/sprites/%s_idle.png" % name))
	sf.add_animation("attack")
	sf.set_animation_loop("attack", false)
	sf.set_animation_speed("attack", 14.0)
	var sheet: Texture2D = load("res://assets/sprites/%s_attack.png" % name)
	for i in 4:
		var at := AtlasTexture.new()
		at.atlas = sheet
		at.region = Rect2(float(i * 132), 0.0, 132.0, 132.0)
		sf.add_frame("attack", at, 1.0)
	var was_playing := _player.animation
	_player.sprite_frames = sf
	_player.play("idle")


func _make_player() -> AnimatedSprite2D:
	var sf := SpriteFrames.new()
	if sf.has_animation("default"):
		sf.remove_animation("default")
	sf.add_animation("idle")
	sf.set_animation_loop("idle", true)
	sf.set_animation_speed("idle", 2.0)
	sf.add_frame("idle", load("res://assets/sprites/player_idle.png"))
	sf.add_animation("attack")
	sf.set_animation_loop("attack", false)
	sf.set_animation_speed("attack", 14.0)
	var sheet: Texture2D = load("res://assets/sprites/player_attack.png")
	for i in 4:
		var at := AtlasTexture.new()
		at.atlas = sheet
		at.region = Rect2(float(i * 132), 0.0, 132.0, 132.0)
		sf.add_frame("attack", at, 1.0)

	var p := AnimatedSprite2D.new()
	p.sprite_frames = sf
	p.scale = Vector2(PLAYER_S, PLAYER_S)
	p.position = Vector2(176, GROUND_Y - 60.0 * PLAYER_S)
	p.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	p.modulate = Color(1.25, 1.28, 1.32, 1.0)
	p.play("idle")
	p.animation_finished.connect(func() -> void: p.play("idle"))
	return p


func _stat_col(caption: String, value: String) -> Array:
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cap := Kit.label(caption, 15, Color(Kit.DIM.r, Kit.DIM.g, Kit.DIM.b, 0.7))
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(cap)
	var val := Kit.label(value, 22, Kit.PAPER)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(val)
	return [vb, val]


func _make_skill_button(sk: Dictionary, pos: Vector2) -> Dictionary:
	var id := str(sk["id"])
	var btn := Kit.flat_button(SKILL_W, SKILL_H)
	btn.position = pos
	btn.size = Vector2(SKILL_W, SKILL_H)
	add_child(btn)

	var vb := VBoxContainer.new()
	vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vb.offset_top = 10
	vb.offset_bottom = -8
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 2)
	btn.add_child(vb)

	var nm := Kit.label(str(sk["name"]), 20, Kit.GOLD_HI)
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(nm)

	var sub := Kit.label("", 12, Color(Kit.DIM.r, Kit.DIM.g, Kit.DIM.b, 0.85))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	vb.add_child(sub)

	var cd_label := Kit.label("", 12, Color(1.0, 0.6, 0.5, 0.95))
	cd_label.position = pos + Vector2(10, 6)
	cd_label.size = Vector2(90, 18)
	add_child(cd_label)

	btn.pressed.connect(_on_skill.bind(id))

	var up := Kit.flat_button(62, 30)
	# 作为页面顶层控件，避免嵌套按钮的命中问题
	up.position = pos + Vector2(SKILL_W - 70, SKILL_H - 34)
	up.size = Vector2(62, 30)
	Kit.style_button(up, Kit.PURPLE, true)
	var ul := Kit.label("升级", 14, Kit.PURPLE)
	ul.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ul.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ul.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	up.add_child(ul)
	up.pressed.connect(_on_upgrade.bind(id))
	add_child(up)

	return {"btn": btn, "name": nm, "sub": sub, "up": up, "up_lbl": ul, "cd": cd_label}


func _build_record() -> void:
	var panel := PanelContainer.new()
	panel.position = Vector2(40, 832)
	panel.custom_minimum_size = Vector2(640, 140)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel",
		Kit.panel(Color(0.04, 0.07, 0.10, 0.86), Color(Kit.GOLD.r, Kit.GOLD.g, Kit.GOLD.b, 0.18), 1, 14, 8))
	add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_bottom", 8)
	panel.add_child(margin)

	var vb := VBoxContainer.new()
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_theme_constant_override("separation", 6)
	margin.add_child(vb)

	var cap := Kit.label("战绩", 16, Color(Kit.GOLD.r, Kit.GOLD.g, Kit.GOLD.b, 0.55))
	_rec_cap = cap
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(cap)

	var hb := HBoxContainer.new()
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(hb)

	var c1 := _stat_col("累计灵石", "0")
	rec_stone = c1[1]
	hb.add_child(c1[0])
	var c2 := _stat_col("斩妖", "0")
	rec_kill = c2[1]
	hb.add_child(c2[0])
	var c3 := _stat_col("最深", "第 1 层")
	rec_floor = c3[1]
	hb.add_child(c3[0])

	var foot := Kit.glow("灵石可在「弟子」页招募门人，亦可为其提升修为", 15,
		Color(Kit.DIM.r, Kit.DIM.g, Kit.DIM.b, 0.7), 6)
	foot.position = Vector2(40, 990)
	foot.size = Vector2(640, 22)
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(foot)


func _make_anim(path: String, fsize: int, count: int, fps: float, pos: Vector2, sc: float) -> AnimatedSprite2D:
	var sf := SpriteFrames.new()
	if sf.has_animation("default"):
		sf.remove_animation("default")
	sf.add_animation("play")
	sf.set_animation_speed("play", fps)
	sf.set_animation_loop("play", false)
	var sheet: Texture2D = load(path)
	for i in count:
		var at := AtlasTexture.new()
		at.atlas = sheet
		at.region = Rect2(float(i * fsize), 0.0, float(fsize), float(fsize))
		sf.add_frame("play", at, 1.0)
	var s := AnimatedSprite2D.new()
	s.sprite_frames = sf
	s.position = pos
	s.scale = Vector2(sc, sc)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.visible = false
	add_child(s)
	return s


func _play_anim(s: AnimatedSprite2D, pos: Vector2) -> void:
	if not s:
		return
	s.position = pos
	s.visible = true
	s.frame = 0
	s.play("play")


# ——— 动画 ———

func _process(delta: float) -> void:
	_refresh_skills()
	_tick_bars(delta)
	if _tt_quit:
		_tt_quit.visible = game.tt_mode
	if game.tt_mode and not _was_tt:
		_was_tt = true
	elif not game.tt_mode:
		_was_tt = false
	_idle += delta
	if _player:
		_player.position.y = GROUND_Y - 60.0 * PLAYER_S + sin(_idle * 2.2) * 2.0
	if _monster and not _busy:
		_monster.position.y = GROUND_Y - 156 + sin(_idle * 1.7 + 1.0) * 3.0
	_mon_atk_cd -= delta
	if _mon_atk_cd <= 0.0:
		_mon_atk_cd = 2.4 + randf() * 1.2
		_monster_attack()
	if _combo > 0:
		_combo_timer -= delta
		if _combo_timer <= 0.0:
			_combo = 0
			_combo_label.modulate.a = 0.0


func _player_attack() -> void:
	if _busy or not _player:
		return
	_player.play("attack")
	var tw := create_tween()
	tw.tween_property(_player, "position:x", 176.0 + 46.0, 0.10)
	tw.tween_property(_player, "position:x", 176.0, 0.18)


func _monster_attack() -> void:
	if _busy or _monster == null:
		return
	var tw := create_tween()
	tw.tween_property(_monster, "position:x", 390.0 - 62.0, 0.11)
	tw.tween_property(_monster, "position:x", 390.0, 0.20)
	if _player:
		var t2 := create_tween()
		t2.tween_property(_player, "modulate", Color(2.0, 1.0, 1.0, 1.0), 0.06)
		t2.tween_property(_player, "modulate", Color(1.25, 1.28, 1.32, 1.0), 0.18)


func _banner(text: String, col: Color, size: int = 40) -> void:
	var l := Kit.glow(text, size, col, 10)
	l.position = Vector2(40, 300)
	l.size = Vector2(640, size + 20)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.modulate.a = 0.0
	l.scale = Vector2(0.9, 0.9)
	l.pivot_offset = Vector2(320, (size + 20) * 0.5)
	add_child(l)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "modulate:a", 1.0, 0.12)
	tw.tween_property(l, "scale", Vector2(1.0, 1.0), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.chain().tween_interval(0.55)
	tw.chain().tween_property(l, "modulate:a", 0.0, 0.35)
	tw.chain().tween_callback(l.queue_free)


func _flash(col: Color, alpha: float, dur: float) -> void:
	var r := ColorRect.new()
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r.color = Color(col.r, col.g, col.b, 0.0)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(r)
	var tw := create_tween()
	tw.tween_property(r, "color", Color(col.r, col.g, col.b, alpha), dur * 0.25)
	tw.tween_property(r, "color", Color(col.r, col.g, col.b, 0.0), dur * 0.75)
	tw.tween_callback(r.queue_free)


func _monster_hurt() -> void:
	if not _monster or _busy:
		return
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_monster, "modulate", Color(1.6, 0.7, 0.7, 1), 0.05)
	tw.tween_property(_monster, "position:x", 390.0 + 10.0, 0.05)
	var tw2 := create_tween().set_parallel(true)
	tw2.tween_property(_monster, "modulate", Color(1, 1, 1, 1), 0.12)
	tw2.tween_property(_monster, "position:x", 390.0, 0.12)


func _on_kill(_floor: int, stones: float) -> void:
	if _busy:
		return
	_busy = true
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_monster, "modulate:a", 0.0, 0.22)
	tw.tween_property(_monster, "scale", Vector2(0.85, 0.85), 0.22)
	_ring(Vector2(500, 360), Color(1.0, 0.85, 0.5), 3.4)
	var l := Kit.glow("+%s 灵石" % Fmt.num(stones), 22, Kit.GOLD_HI, 6)
	l.position = Vector2(420, 330)
	l.size = Vector2(220, 30)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(l)
	var tw2 := create_tween().set_parallel(true)
	tw2.tween_property(l, "position:y", 270.0, 0.8)
	tw2.tween_property(l, "modulate:a", 0.0, 0.8)
	tw2.chain().tween_callback(l.queue_free)
	await get_tree().create_timer(0.24).timeout
	_monster.modulate = Color(1, 1, 1, 1)
	_monster.scale = Vector2(1, 1)
	_monster.position = Vector2(390, GROUND_Y - 156)
	_busy = false
	_refresh_monster()
	_set_outfit(_outfit_for_realm(game.realm))


func _refresh_monster() -> void:
	var key: String = game.enemy_sprite()
	var path := "res://assets/sprites/%s.png" % key
	if path != _monster_key:
		_monster_key = path
		if ResourceLoader.exists(path):
			_monster.texture = load(path)
	_monster.modulate = Color(1, 1, 1, 1)
	_monster.scale = Vector2(1, 1)


func _on_hit(amount: float, crit: bool, emul: float) -> void:
	_monster_hurt()
	if crit:
		_play_spark()
	var color := Color(0.92, 0.94, 0.96)
	var size := 17
	if crit:
		color = Color(1.0, 0.86, 0.45)
		size = 25
	elif emul > 1.05:
		color = Color(0.58, 0.92, 1.0)
		size = 20
	elif emul < 0.95:
		color = Color(0.95, 0.55, 0.5)
	var l := Kit.label(("暴击 " if crit else "") + Fmt.num(amount), size, color)
	l.position = Vector2(360 + randf_range(-40, 60), 340 + randf_range(-30, 30))
	l.size = Vector2(200, 30)
	add_child(l)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(l, "position:y", l.position.y - 54.0, 0.6)
	tw.tween_property(l, "modulate:a", 0.0, 0.6)
	tw.chain().tween_callback(l.queue_free)

	var c: int = game.combo
	if c >= 3:
		_combo_label.text = "连击 ×%d  +%d%%" % [c, int((game.combo_bonus() - 1.0) * 100.0)]
		_combo_label.modulate.a = 1.0


func _play_spark() -> void:
	for sp in _sparks:
		if not sp.visible:
			_play_anim(sp, Vector2(420 + randf_range(-30, 60), 330 + randf_range(-20, 30)))
			return


func _ring(pos: Vector2, col: Color, scale_to: float = 4.0) -> void:
	var p := Panel.new()
	p.position = pos - Vector2(40, 40)
	p.size = Vector2(80, 80)
	p.pivot_offset = Vector2(40, 40)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0)
	sb.border_color = col
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(40)
	p.add_theme_stylebox_override("panel", sb)
	add_child(p)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(p, "scale", Vector2(scale_to, scale_to), 0.5)
	tw.tween_property(p, "modulate:a", 0.0, 0.5)
	tw.chain().tween_callback(p.queue_free)


func _on_chapter_clear(_idx: int, cname: String) -> void:
	_flash(Color(1.0, 0.9, 0.6), 0.4, 0.9)
	_banner("「%s」通 关" % cname, Kit.GOLD_HI, 44)
	_ring(Vector2(500, 360), Color(1.0, 0.9, 0.55), 5.0)
	_toast("仙缘 +%d · 全章产出 +8%%" % int(game.chapter()["reward"]))


func _on_boss_event(kind: String) -> void:
	match kind:
		"break":
			_flash(Color(0.5, 0.9, 1.0), 0.30, 0.45)
			_ring(Vector2(500, 360), Color(0.5, 0.9, 1.0), 4.6)
			_banner("护 盾 破 碎", Kit.GOLD_HI)
			_toast("破绽 10 秒 · 伤害 ×2")
		"interrupt":
			_flash(Color(1.0, 0.85, 0.45), 0.26, 0.4)
			_ring(Vector2(500, 360), Color(1.0, 0.85, 0.45), 3.4)
			_banner("断", Kit.GOLD_HI, 64)
			_toast("妖物眩晕 3 秒 · 伤害 ×1.5")
		"charge":
			_flash(Color(1.0, 0.35, 0.3), 0.16, 0.3)
			_toast("妖物回气，护盾与气血恢复")
		"fail":
			_flash(Color(0.9, 0.2, 0.2), 0.32, 0.5)
			_banner("守 关 失 利", Color(1.0, 0.5, 0.45))
			_toast("战意 +%d%%" % int(game.MERCY_STEP * 100.0))
		"retreat":
			_toast("妖物遁走 · 退回上一层")


func _on_skill(id: String) -> void:
	if not game.skill_ready(id):
		_toast("冷却中")
		return
	_do_cast(id)


func _do_cast(id: String) -> void:
	if _casting or _player == null:
		return
	_casting = true
	match id:
		"sword":
			await _cast_sword()
		"myriad":
			await _cast_myriad()
		_:
			await _cast_aura()
	_casting = false


func _windup(back: float, dur: float, glow: float) -> void:
	var t := create_tween()
	t.set_parallel(true)
	t.tween_property(_player, "position:x", 176.0 - back, dur)
	t.tween_property(_player, "modulate", Color(glow, glow, glow * 1.05, 1.0), dur)
	await t.finished


func _cast_sword() -> void:
	await _windup(12.0, 0.09, 1.5)
	_player.modulate = Color(1.25, 1.28, 1.32, 1.0)
	if not game.cast_skill("sword"):
		return
	_player.play("attack")
	var t := create_tween()
	t.tween_property(_player, "position:x", 176.0 + 62.0, 0.08)
	t.tween_property(_player, "position:x", 176.0, 0.18)
	_slash.scale = Vector2(2.6, 2.6)
	_play_anim(_slash, Vector2(352, 340))
	_slash.modulate = game.ELEMENTS[game.player_element()]["color"]
	await get_tree().create_timer(0.28).timeout


func _cast_myriad() -> void:
	# 起跳蓄力
	var t0 := create_tween()
	t0.set_parallel(true)
	t0.tween_property(_player, "position:y", GROUND_Y - 60.0 * PLAYER_S - 26.0, 0.14)
	t0.tween_property(_player, "modulate", Color(1.8, 1.8, 2.0, 1.0), 0.14)
	await t0.finished
	_player.modulate = Color(1.25, 1.28, 1.32, 1.0)
	if not game.cast_skill("myriad"):
		return
	_player.play("attack")
	_flash(Color(0.7, 0.9, 1.0), 0.18, 0.3)
	for i in 3:
		_slash.scale = Vector2(3.2 - i * 0.3, 3.2 - i * 0.3)
		_play_anim(_slash, Vector2(420 + i * 18, 320 - i * 14))
		_slash.modulate = Color(0.75, 0.95, 1.0, 1.0)
		await get_tree().create_timer(0.10).timeout
	var t1 := create_tween()
	t1.tween_property(_player, "position:y", GROUND_Y - 60.0 * PLAYER_S, 0.16)
	await t1.finished


func _cast_aura() -> void:
	# 打坐聚气：不位移，原地运气
	var t0 := create_tween()
	t0.set_parallel(true)
	t0.tween_property(_player, "position:y", GROUND_Y - 60.0 * PLAYER_S + 6.0, 0.12)
	t0.tween_property(_player, "modulate", Color(1.9, 1.7, 1.2, 1.0), 0.12)
	await t0.finished
	if not game.cast_skill("aura"):
		return
	_ring(Vector2(176, 360), Color(1.0, 0.88, 0.55), 3.6)
	_ring(Vector2(176, 360), Color(1.0, 0.95, 0.75), 2.2)
	_flash(Color(1.0, 0.85, 0.5), 0.14, 0.35)
	var l := Kit.glow("聚灵", 26, Kit.GOLD_HI, 8)
	l.position = Vector2(96, 268)
	l.size = Vector2(160, 34)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(l)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(l, "position:y", 220.0, 0.7)
	tw.tween_property(l, "modulate:a", 0.0, 0.7)
	tw.chain().tween_callback(l.queue_free)
	var t1 := create_tween()
	t1.set_parallel(true)
	t1.tween_property(_player, "position:y", GROUND_Y - 60.0 * PLAYER_S, 0.22)
	t1.tween_property(_player, "modulate", Color(1.25, 1.28, 1.32, 1.0), 0.22)
	await t1.finished


func _on_upgrade(id: String) -> void:
	var before: int = game.skill_percent(id)
	if game.upgrade_skill(id):
		var after: int = game.skill_percent(id)
		var ui: Dictionary = _skill_ui[id]
		var l := Kit.glow("%d%% → %d%%" % [before, after], 22, Kit.GOLD_HI, 8)
		l.position = ui["btn"].position + Vector2(20, -34)
		l.size = Vector2(170, 30)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(l)
		var tw := create_tween().set_parallel(true)
		tw.tween_property(l, "position:y", l.position.y - 40.0, 0.8)
		tw.tween_property(l, "modulate:a", 0.0, 0.8)
		tw.chain().tween_callback(l.queue_free)
	else:
		_toast("灵石不足或已至顶")


func _refresh_auto() -> void:
	var al: Label = auto_btn.get_meta("label")
	al.text = "自动施放：开" if game.auto_skill else "自动施放：关"
	al.add_theme_color_override("font_color",
		Kit.JADE if game.auto_skill else Color(Kit.DIM.r, Kit.DIM.g, Kit.DIM.b, 0.9))
	Kit.style_button(auto_btn, Kit.JADE, game.auto_skill)


func _refresh_skills() -> void:
	for sk in game.SKILLS:
		var id := str(sk["id"])
		var ui: Dictionary = _skill_ui[id]
		var cd := float(game.skill_cd[id])
		var lv: int = int(game.skill_levels[id])
		var btn: Button = ui["btn"]
		var cache: Dictionary = _skill_cache.get(id, {})

		var sub_text := "  第 %d 重 · %d%%" % [lv, game.skill_percent(id)]
		if str(ui["sub"].text) != sub_text:
			ui["sub"].text = sub_text

		var cd_on := cd > 0.0
		var cd_text := ("冷却 %.1fs" % cd) if cd_on else ""
		if str(ui["cd"].text) != cd_text:
			ui["cd"].text = cd_text

		if bool(cache.get("cd_on", not cd_on)) != cd_on:
			Kit.style_button(btn, Kit.DIM if cd_on else Kit.GOLD, not cd_on)
			cache["cd_on"] = cd_on

		var up: Button = ui["up"]
		var ul: Label = ui["up_lbl"]
		var cost: float = game.skill_cost(id)
		if lv >= game.MAX_SKILL_LV:
			if str(ul.text) != "已满":
				ul.text = "已满"
				Kit.style_button(up, Kit.DIM, false)
				cache["afford"] = false
		else:
			var afford: bool = game.stones >= cost
			var label := "升 %s" % Fmt.num(cost)
			if str(ul.text) != label:
				ul.text = label
			if bool(cache.get("afford", not afford)) != afford:
				Kit.style_button(up, Kit.PURPLE, afford)
				cache["afford"] = afford
		_skill_cache[id] = cache


func _toast(text: String) -> void:
	var p = get_parent()
	if p and p.has_method("toast"):
		p.toast(text)


func refresh() -> void:
	if not is_visible_in_tree():
		return
	stone_label.text = "灵石 %s" % Fmt.num(game.stones)
	if game.tt_mode:
		floor_label.text = "通天路 · 第 %d 段" % game.tt_stage
	else:
		floor_label.text = "第 %d 层 · %s" % [game.floor_num, str(game.chapter()["name"])]
	if game.is_chapter_boss():
		floor_label.text += " · 章主"
	if game.at_cap():
		floor_label.text += " · 境界不足"

	if game.chapter_index() != _chapter:
		var first := _chapter < 0
		_chapter = game.chapter_index()
		if _veil:
			_veil.color = Color(0.02, 0.035, 0.05, 0.72 if game.chapter_index() == 3 else 0.55)
		if _bg:
			_bg.texture = load(game.chapter_bg())
			if not first:
				_bg.modulate.a = 0.0
				var t := create_tween()
				t.tween_property(_bg, "modulate:a", 1.0, 0.6)
		if not first:
			_flash(Color(0.9, 0.85, 0.7), 0.35, 0.7)
			_banner("%s · %s" % [str(game.chapter()["name"]), str(game.chapter()["sub"])], Kit.GOLD_HI, 40)
	enemy_label.text = game.enemy_name()

	_refresh_monster()
	_set_outfit(_outfit_for_realm(game.realm))

	var pe: int = game.player_element()
	var ee: int = game.enemy_element()
	var emul: float = game.element_mult()
	var rel := "势均力敌"
	if emul > 1.05:
		rel = "克制 ×1.3"
	elif emul < 0.95:
		rel = "被克 ×0.8"
	elem_label.text = "我方 %s · 妖物 %s · %s" % [
		str(game.ELEMENTS[pe]["name"]), str(game.ELEMENTS[ee]["name"]), rel]
	elem_label.add_theme_color_override("font_color",
		game.ELEMENTS[pe]["color"] if emul >= 1.0 else Color(0.95, 0.6, 0.55))

	_hp_target = clampf(game.enemy_hp / maxf(game.enemy_max, 1.0), 0.0, 1.0)
	hp_label.text = "%s / %s" % [Fmt.num(maxf(game.enemy_hp, 0.0)), Fmt.num(game.enemy_max)]

	var left_s: float = game.battle_left()
	time_label.text = "剩 %.1fs" % left_s
	time_label.add_theme_color_override("font_color",
		Color(1.0, 0.45, 0.4) if left_s < 5.0 else Color(Kit.PAPER.r, Kit.PAPER.g, Kit.PAPER.b, 0.85))

	power_label.text = Fmt.num(game.attack())
	dps_label.text = Fmt.num(game.attack() * (1.0 + game.crit_chance() * (game.CRIT_MULT - 1.0)) * emul)
	crit_label.text = "%.0f%%" % (game.crit_chance() * 100.0)
	stone_rate_label.text = "+" + Fmt.num(game.stone_reward())

	var boss: bool = game.is_boss()
	shield_bg.visible = boss
	shield_fill.visible = boss
	var shield_txt := ""
	if boss:
		_shield_target = clampf(game.shield / maxf(game.shield_max, 1.0), 0.0, 1.0)
		shield_fill.color = Color(0.45, 0.85, 1.0, 0.95) if game.shield > 0.0 else Color(0.5, 0.5, 0.5, 0.4)
		if game.shield > 0.0:
			shield_txt = "护盾 %s · " % Fmt.num(game.shield)
	var mercy_txt := ""
	if game.boss_mercy > 0:
		mercy_txt = "战意 ×%d（+%d%%） · " % [game.boss_mercy, int(game.MERCY_STEP * 100.0 * game.boss_mercy)]
	if boss:
		if game.boss_stun > 0.0:
			boss_label.text = shield_txt + mercy_txt + "眩晕 %.1fs · 伤害 ×%.1f" % [game.boss_stun, game.boss_damage_mult()]
			boss_label.add_theme_color_override("font_color", Kit.GOLD_HI)
		elif game.boss_break > 0.0:
			boss_label.text = shield_txt + mercy_txt + "破绽 %.1fs · 伤害 ×2" % game.boss_break
			boss_label.add_theme_color_override("font_color", Kit.GOLD_HI)
		elif game.boss_wind <= game.BOSS_WARN_TIME:
			boss_label.text = shield_txt + mercy_txt + "⚠ 蓄力中 · 点技能打断"
			boss_label.add_theme_color_override("font_color", Color(1.0, 0.45, 0.4))
			boss_label.modulate.a = 0.6 + 0.4 * sin(Time.get_ticks_msec() / 90.0)
		else:
			boss_label.text = shield_txt + mercy_txt + ("%s · 蓄力 %.0fs" % ["章主" if game.is_chapter_boss() else "守关", game.boss_wind])
			boss_label.add_theme_color_override("font_color", Color(0.95, 0.62, 0.55))
			boss_label.modulate.a = 1.0
	else:
		boss_label.modulate.a = 1.0
		if game.boss_mercy > 0:
			boss_label.text = "战意 ×%d · 下次守关伤害 +%d%%" % [
				game.boss_mercy, int(game.MERCY_STEP * 100.0 * game.boss_mercy)]
			boss_label.add_theme_color_override("font_color", Kit.GOLD_HI)
		else:
			boss_label.text = ""

	if _rec_cap:
		_rec_cap.text = "战绩 · 通关 %d/%d" % [game.cleared.size(), game.CHAPTERS.size()]

	if rec_stone:
		rec_stone.text = Fmt.num(game.stones_total)
		rec_kill.text = str(game.kills)
		rec_floor.text = "第 %d 层" % game.max_floor
	_refresh_auto()

func show_fx() -> void:
	if _player:
		_player.play("attack")
		_player.frame = 1
		_player.pause()
	_play_anim(_slash, Vector2(340, 340))
	_play_spark()
	_combo_label.text = "连击 ×9"
	_combo_label.modulate.a = 1.0
	_ring(Vector2(360, 340), Color(0.6, 0.9, 1.0), 3.0)

func _tick_bars(delta: float) -> void:
	# 换怪 / 换护盾上限时直接跳位，不做插值
	if absf(game.enemy_max - _last_max) > 0.001:
		_last_max = game.enemy_max
		_hp_disp = _hp_target
	if absf(game.shield_max - _last_shield_max) > 0.001:
		_last_shield_max = game.shield_max
		_shield_disp = _shield_target

	var k := 1.0 - exp(-delta * 14.0)
	_hp_disp = lerpf(_hp_disp, _hp_target, k)
	_shield_disp = lerpf(_shield_disp, _shield_target, k)
	if hp_fill:
		hp_fill.size.x = 600.0 * clampf(_hp_disp, 0.0, 1.0)
	if shield_fill:
		shield_fill.size.x = 600.0 * clampf(_shield_disp, 0.0, 1.0)
