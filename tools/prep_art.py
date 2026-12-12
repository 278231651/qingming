#!/usr/bin/env python3
"""把 AI 生成的素材处理成游戏可直接用的 PNG。

用法：
    python3 tools/prep_art.py 原图目录或文件... [-o 输出目录] [--max 1600] [--tol 26]

做的事：
    1. 自动识别纯色背景（取四角像素中位数），把接近背景的像素变透明，边缘做软过渡
    2. 按 Alpha 裁掉空白边
    3. 等比缩放到最长边不超过 --max
    4. 存成 RGBA PNG，并在同目录生成 *_dark.png 预览（深色底），方便看边缘

适合：AI 出的白底/黑底角色立绘、法宝、图标。
不适合：背景和主体颜色接近、带复杂背景的图（这种要靠 rembg 之类分割模型）。
"""
import argparse
import sys
from pathlib import Path

import numpy as np
from PIL import Image


def detect_bg(rgb: np.ndarray) -> np.ndarray:
    h, w, _ = rgb.shape
    k = max(2, min(h, w) // 60)
    corners = np.concatenate([
        rgb[:k, :k].reshape(-1, 3),
        rgb[:k, -k:].reshape(-1, 3),
        rgb[-k:, :k].reshape(-1, 3),
        rgb[-k:, -k:].reshape(-1, 3),
    ])
    return np.median(corners, axis=0)


def cut_background(img: Image.Image, tol: float, feather: float) -> Image.Image:
    img = img.convert("RGBA")
    arr = np.asarray(img).astype(np.float32)
    rgb = arr[:, :, :3]
    bg = detect_bg(rgb)
    dist = np.linalg.norm(rgb - bg, axis=2)

    alpha = np.clip((dist - tol) / max(feather, 1e-3), 0.0, 1.0)
    # 已有透明的地方保留透明
    alpha = alpha * (arr[:, :, 3] / 255.0)
    out = arr.copy()
    out[:, :, 3] = alpha * 255.0
    return Image.fromarray(out.astype(np.uint8), "RGBA")


def trim(img: Image.Image, threshold: int = 8) -> Image.Image:
    alpha = np.asarray(img)[:, :, 3]
    ys, xs = np.where(alpha > threshold)
    if len(xs) == 0:
        return img
    box = (int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1)
    return img.crop(box)


def preview(img: Image.Image, bg=(10, 22, 34)) -> Image.Image:
    canvas = Image.new("RGBA", img.size, (*bg, 255))
    canvas.alpha_composite(img)
    return canvas.convert("RGB")


def process(path: Path, outdir: Path, max_side: int, tol: float, feather: float) -> Path:
    img = Image.open(path)
    img = cut_background(img, tol, feather)
    img = trim(img)
    w, h = img.size
    if max(w, h) > max_side:
        scale = max_side / float(max(w, h))
        img = img.resize((max(1, int(w * scale)), max(1, int(h * scale))), Image.LANCZOS)
    outdir.mkdir(parents=True, exist_ok=True)
    dst = outdir / (path.stem + ".png")
    img.save(dst)
    preview(img).save(outdir / (path.stem + "_dark.png"))
    print(f"{path.name} -> {dst.name}  {img.size[0]}x{img.size[1]}")
    return dst


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("inputs", nargs="+")
    ap.add_argument("-o", "--out", default="art_out")
    ap.add_argument("--max", type=int, default=1600)
    ap.add_argument("--tol", type=float, default=26.0)
    ap.add_argument("--feather", type=float, default=26.0)
    args = ap.parse_args()

    files: list[Path] = []
    for item in args.inputs:
        p = Path(item)
        if p.is_dir():
            files += [f for f in sorted(p.iterdir())
                      if f.suffix.lower() in (".png", ".jpg", ".jpeg", ".webp")]
        elif p.is_file():
            files.append(p)
    if not files:
        print("没有找到图片", file=sys.stderr)
        return 1

    out = Path(args.out)
    for f in files:
        try:
            process(f, out, args.max, args.tol, args.feather)
        except Exception as exc:  # noqa: BLE001
            print(f"处理失败 {f}: {exc}", file=sys.stderr)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
