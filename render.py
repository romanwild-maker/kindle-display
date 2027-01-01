"""Turns HTML screens into 8-bit greyscale pictures for the Kindle."""
import os, subprocess, tempfile
from PIL import Image

ROOT = os.path.dirname(os.path.abspath(__file__))
W, H = 1680, 1264        # Kindle Oasis, landscape
SPARE = 200              # headless Chrome can lose height; render taller and crop

def render(src, out_prefix):
    with open(src, encoding="utf-8") as f:
        page = f.read()
    page = page.replace("html, body { height: 100%;", "html, body { height: %dpx;" % H)
    page = page.replace("document.documentElement.clientHeight", str(H))
    with tempfile.TemporaryDirectory() as tmp:
        s, shot = os.path.join(tmp, "p.html"), os.path.join(tmp, "s.png")
        with open(s, "w", encoding="utf-8") as f:
            f.write(page)
        subprocess.run(["google-chrome", "--headless", "--no-sandbox", "--disable-gpu",
                        "--hide-scrollbars", "--force-device-scale-factor=1",
                        "--window-size=%d,%d" % (W, H + SPARE), "--screenshot=" + shot,
                        "file://" + s], check=True, timeout=90)
        img = Image.open(shot).convert("L").crop((0, 0, W, H))
    img.save(out_prefix + ".png")
    img.transpose(Image.ROTATE_90).save(out_prefix + "-left.png")
    img.transpose(Image.ROTATE_270).save(out_prefix + "-right.png")
    print("rendered", os.path.basename(out_prefix), img.size)

site = os.path.join(ROOT, "site")
render(os.path.join(site, "index.html"), os.path.join(site, "display"))
for name in ("menu", "hue"):
    src = os.path.join(ROOT, "screens", name + ".html")
    if os.path.exists(src):
        render(src, os.path.join(site, name))
