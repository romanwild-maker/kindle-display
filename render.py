"""Turns site/index.html into 8-bit greyscale pictures for the Kindle's screen."""
import os, subprocess, tempfile
from PIL import Image

W, H = 1680, 1264       # Kindle Oasis, landscape
SPARE = 200             # headless Chrome can lose some height, so render taller and crop
site = os.path.join(os.path.dirname(os.path.abspath(__file__)), "site")
with open(os.path.join(site, "index.html"), encoding="utf-8") as f:
    page = f.read().replace("html, body { height: 100%;", "html, body { height: %dpx;" % H)
page = page.replace("document.documentElement.clientHeight", str(H))
with tempfile.TemporaryDirectory() as tmp:
    src, shot = os.path.join(tmp, "page.html"), os.path.join(tmp, "shot.png")
    with open(src, "w", encoding="utf-8") as f:
        f.write(page)
    subprocess.run(["google-chrome", "--headless", "--no-sandbox", "--disable-gpu",
                    "--hide-scrollbars", "--force-device-scale-factor=1",
                    "--window-size=%d,%d" % (W, H + SPARE), "--screenshot=" + shot,
                    "file://" + src], check=True, timeout=90)
    img = Image.open(shot).convert("L").crop((0, 0, W, H))
img.save(os.path.join(site, "display.png"))
img.transpose(Image.ROTATE_90).save(os.path.join(site, "display-left.png"))
img.transpose(Image.ROTATE_270).save(os.path.join(site, "display-right.png"))
print("Rendered", img.size, img.mode)
