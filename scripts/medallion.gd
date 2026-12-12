extends Node2D
## 灵台：外环刻度 + 飞旋光点 + 呼吸光晕

var t := 0.0
var energy := 1.0
var radius := 150.0


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func _draw() -> void:
	var c := Vector2.ZERO
	var gold := Color(0.94, 0.82, 0.56, 1.0)
	var jade := Color(0.55, 0.92, 1.0, 1.0)

	# 呼吸光晕
	var breath := 0.5 + 0.5 * sin(t * 1.3)
	draw_circle(c, radius * 0.62, Color(0.25, 0.65, 0.85, 0.05 + 0.035 * breath))
	draw_circle(c, radius * 0.38, Color(0.55, 0.90, 1.0, 0.04 + 0.03 * breath))

	# 外环
	draw_arc(c, radius, 0.0, TAU, 128, Color(gold.r, gold.g, gold.b, 0.34), 1.4, true)
	draw_arc(c, radius - 9.0, 0.0, TAU, 128, Color(gold.r, gold.g, gold.b, 0.13), 1.0, true)
	draw_arc(c, radius * 0.73, -0.6, TAU - 1.9, 96, Color(gold.r, gold.g, gold.b, 0.16), 1.0, true)

	# 刻度
	for i in 60:
		var a := TAU * float(i) / 60.0 + t * 0.045
		var long := i % 5 == 0
		var inner := radius + 5.0
		var outer := inner + (13.0 if long else 6.0)
		var col := Color(gold.r, gold.g, gold.b, 0.34 if long else 0.16)
		var dir := Vector2(cos(a), sin(a))
		draw_line(c + dir * inner, c + dir * outer, col, 1.5 if long else 1.0, true)

	# 飞旋光点（三层，正反交错）
	for i in 3:
		var speed := 0.30 + 0.11 * i
		var sgn := 1.0 if i % 2 == 0 else -1.0
		var ang := t * speed * sgn + float(i) * 2.1
		var rad := radius - 30.0 - float(i) * 26.0
		for k in 8:
			var a2 := ang - float(k) * 0.055 * sgn
			var r2 := rad + sin(t * 1.7 + float(k) * 0.4 + float(i)) * 2.0
			var fade := 1.0 - float(k) / 8.0
			draw_circle(c + Vector2(cos(a2), sin(a2)) * r2,
				2.6 * fade + 0.6, Color(jade.r, jade.g, jade.b, 0.16 * fade * fade))
		draw_circle(c + Vector2(cos(ang), sin(ang)) * rad, 3.4, Color(0.85, 0.97, 1.0, 0.9))

	# 内圈符文点
	for i in 12:
		var a3 := TAU * float(i) / 12.0 - t * 0.09
		draw_circle(c + Vector2(cos(a3), sin(a3)) * (radius * 0.55), 1.6,
			Color(gold.r, gold.g, gold.b, 0.35 + 0.25 * sin(t * 2.0 + float(i))))
