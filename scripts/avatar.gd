extends Sprite2D
## 打坐修士立绘：呼吸起伏 + 点击时轻微放大

var _t := 0.0
var _pop := 1.0
var _base := Vector2.ZERO


func _ready() -> void:
	_base = position
	# 按贴图高度自适应：目标屏幕高度约 360px
	if texture:
		var h := float(texture.get_height())
		if h > 0.0:
			scale = Vector2(330.0 / h, 330.0 / h)


func _process(delta: float) -> void:
	_t += delta
	_pop = move_toward(_pop, 1.0, delta * 1.8)
	var breath := sin(_t * 0.85)
	position = _base + Vector2(0.0, breath * 2.2)
	var s := (330.0 / float(texture.get_height() if texture else 1100.0)) * _pop
	scale = Vector2(s, s * (1.0 + breath * 0.006))


func pulse() -> void:
	_pop = 1.03
