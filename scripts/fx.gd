extends CanvasLayer
## 特效：突破时的闪光、冲击环、粒子爆发、题字

const FONT_PATH := "res://fonts/LXGWWenKai-Medium.ttf"

var _flash: ColorRect
var _tex: ImageTexture


class Ring extends Node2D:
	var r := 0.0
	var alpha := 1.0
	var width := 3.0

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		if alpha <= 0.01:
			return
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 128, Color(0.96, 0.88, 0.68, alpha), width, true)
		draw_arc(Vector2.ZERO, r * 0.9, 0.0, TAU, 128, Color(0.62, 0.94, 1.0, alpha * 0.55), 1.6, true)


func _ready() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_flash = ColorRect.new()
	_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flash.color = Color(0.95, 0.97, 1.0, 0.0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_flash)


func _mote_texture() -> ImageTexture:
	if _tex:
		return _tex
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	for y in 32:
		for x in 32:
			var d := Vector2(float(x) - 15.5, float(y) - 15.5).length() / 16.0
			var a := clampf(1.0 - d, 0.0, 1.0)
			a = a * a * a
			img.set_pixel(x, y, Color(1, 1, 1, a))
	_tex = ImageTexture.create_from_image(img)
	return _tex


func play_breakthrough(realm_name: String) -> void:
	var center := get_viewport().get_visible_rect().size * 0.5

	# 闪白
	_flash.color = Color(0.95, 0.97, 1.0, 0.0)
	var tw := create_tween()
	tw.tween_property(_flash, "color", Color(0.93, 0.97, 1.0, 0.42), 0.08)
	tw.tween_property(_flash, "color", Color(0.93, 0.97, 1.0, 0.0), 0.55)

	# 三重冲击环
	for i in 3:
		var ring := Ring.new()
		ring.position = center
		ring.width = 3.0 - float(i) * 0.7
		add_child(ring)
		var delay := 0.14 * float(i)
		var t2 := create_tween().set_parallel(true)
		t2.tween_property(ring, "r", 620.0, 1.0).set_delay(delay).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		t2.tween_property(ring, "alpha", 0.0, 0.85).set_delay(delay + 0.12)
		t2.chain().tween_callback(ring.queue_free)

	# 灵气迸发
	var p := CPUParticles2D.new()
	p.position = center
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = 90
	p.lifetime = 1.8
	p.direction = Vector2(0, -1)
	p.spread = 180.0
	p.gravity = Vector2(0, 90)
	p.initial_velocity_min = 140.0
	p.initial_velocity_max = 640.0
	p.scale_amount_min = 0.10
	p.scale_amount_max = 0.34
	p.color = Color(0.78, 0.96, 1.0, 1.0)
	p.texture = _mote_texture()
	p.emitting = true
	add_child(p)
	var t3 := create_tween()
	t3.tween_interval(2.6)
	t3.tween_callback(p.queue_free)

	# 题字
	var font: Font = load(FONT_PATH)
	var cap := Label.new()
	cap.text = "突破 · %s" % realm_name
	cap.add_theme_font_override("font", font)
	cap.add_theme_font_size_override("font_size", 72)
	cap.add_theme_color_override("font_color", Color(1.0, 0.92, 0.74, 1.0))
	cap.add_theme_color_override("font_outline_color", Color(0.04, 0.06, 0.10, 1.0))
	cap.add_theme_constant_override("outline_size", 14)
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cap.size = Vector2(680, 100)
	cap.position = center + Vector2(-340, -190)
	cap.pivot_offset = cap.size * 0.5
	cap.modulate.a = 0.0
	cap.scale = Vector2(0.86, 0.86)
	add_child(cap)
	var t4 := create_tween()
	t4.set_parallel(true)
	t4.tween_property(cap, "modulate:a", 1.0, 0.25)
	t4.tween_property(cap, "scale", Vector2(1.0, 1.0), 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t4.chain().tween_interval(1.4)
	t4.chain().tween_property(cap, "modulate:a", 0.0, 0.7)
	t4.chain().tween_callback(cap.queue_free)


func ambient_motes(center: Vector2, radius: float) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.position = center
	p.amount = 70
	p.lifetime = 9.0
	p.preprocess = 6.0
	p.direction = Vector2(0, -1)
	p.spread = 22.0
	p.gravity = Vector2(0, -6)
	p.initial_velocity_min = 8.0
	p.initial_velocity_max = 26.0
	p.scale_amount_min = 0.05
	p.scale_amount_max = 0.16
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(radius * 2.4, 12.0)
	p.color = Color(0.66, 0.92, 1.0, 0.45)
	p.texture = _mote_texture()
	return p
