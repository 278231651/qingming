from PIL import Image
import numpy as np
import glob, os, sys

def key_white(img, tol=26, feather=26):
    arr = np.asarray(img).astype(np.float32)
    rgb = arr[:,:,:3]
    h, w, _ = rgb.shape
    k = max(2, min(h, w)//40)
    border = np.concatenate([rgb[:k,:].reshape(-1,3), rgb[-k:,:].reshape(-1,3),
                             rgb[:,:k].reshape(-1,3), rgb[:,-k:].reshape(-1,3)])
    bg = np.median(border, axis=0)
    dist = np.linalg.norm(rgb-bg, axis=2)
    a = np.clip((dist-tol)/feather, 0, 1)
    aa = np.clip(a, 1e-4, 1.0)[..., None]
    fixed = np.clip((rgb-(1.0-aa)*bg)/aa, 0, 255)
    return Image.fromarray(np.dstack([fixed, a*255]).astype(np.uint8), "RGBA")

def trim(img, th=24):
    al = np.asarray(img)[:,:,3]
    ys, xs = np.where(al > th)
    if len(xs) == 0:
        return img
    return img.crop((int(xs.min()), int(ys.min()), int(xs.max())+1, int(ys.max())+1))

def to_pixel(img, target_h=120):
    w, h = img.size
    s = target_h / h
    sm = img.resize((max(1, int(w*s)), target_h), Image.BOX)
    sm.putalpha(sm.split()[-1].point(lambda v: 0 if v < 60 else 255))
    return sm

for path in sorted(glob.glob("raw_art/tt/tt*.png")):
    name = os.path.basename(path).replace(".png", "")
    out = "assets/sprites/%s.png" % name
    try:
        im = Image.open(path).convert("RGBA")
        w, h = im.size
        im = im.crop((int(w*0.08), int(h*0.08), int(w*0.92), int(h*0.92)))
        im = key_white(im)
        im = trim(im)
        im = to_pixel(im, 128)
        im.save(out)
        print(name, im.size)
    except Exception as e:
        print(name, "失败", e)
