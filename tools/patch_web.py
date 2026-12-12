"""导出后处理：限制 devicePixelRatio，避免高分屏按 3x 渲染整屏着色器。"""
import sys, re
path = sys.argv[1] if len(sys.argv) > 1 else "build/index.html"
html = open(path, encoding="utf-8").read()
if "DPR_CAP" not in html:
    inject = """<script>
// DPR_CAP: 限制渲染倍率，高分屏下按 2x 渲染再缩放，兼顾清晰度与性能
(function () {
  var cap = 2;
  var real = window.devicePixelRatio || 1;
  if (real > cap) {
    try {
      Object.defineProperty(window, 'devicePixelRatio', { get: function () { return cap; }, configurable: true });
    } catch (e) {}
  }
})();
</script>
"""
    idx = html.find("</head>")
    html = html[:idx] + inject + html[idx:]
open(path, "w", encoding="utf-8").write(html)
print("已注入 DPR 限制:", path)
