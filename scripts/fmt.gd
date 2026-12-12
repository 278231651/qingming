
## 数字 / 时间格式化

const UNITS := ["万", "亿", "兆", "京", "垓", "秭"]


static func num(v: float) -> String:
	if v < 0.0:
		return "0"
	if v < 1000.0:
		if v < 10.0:
			return "%.1f" % v
		return "%d" % int(v)
	if v < 10000.0:
		return "%d" % int(v)
	var x := v / 10000.0
	var i := 0
	while x >= 10000.0 and i < UNITS.size() - 1:
		x /= 10000.0
		i += 1
	if x >= 1000.0:
		return "%d%s" % [int(x), UNITS[i]]
	if x >= 100.0:
		return "%.0f%s" % [x, UNITS[i]]
	return "%.2f%s" % [x, UNITS[i]]


static func duration(seconds: float) -> String:
	var s := int(seconds)
	var h := s / 3600
	var m := (s % 3600) / 60
	if h > 0:
		return "%d 时 %d 分" % [h, m]
	if m > 0:
		return "%d 分" % m
	return "%d 秒" % s
