# Kindle Claude Hue

A live, touch-driven **Philips Hue remote** that runs entirely on a jailbroken
**Kindle Oasis 2**. Rooms across the top, per-lamp on/off, tappable 20-segment
brightness bars, a per-room all-lights switch, and the page buttons wired to
exit / toggle the reading light. All on e-ink, fully on-device, no companion server.

![Kindle Claude Hue — live demo](assets/demo.gif)

> **About the repo name:** it's called `kindle-display` after the *original* idea —
> an always-on e-ink info screen (date, weather, a daily thought). We trailed off into
> the Hue remote instead and never built that, so it's parked as a **future project**.
> A bit of leftover scaffolding for it still lives in `build.py` / `render.py` /
> `template.html` / `site/`, but everything that matters here is the Hue remote.

---

## The device

- **Kindle Oasis 2** (9th-gen, 2017). FBInk reports it as *"Cognac on Zelda"*.
- SoC: NXP **i.MX7**, ARM **Cortex-A7** (`armv7l`). Firmware **5.14.3.0.1**.
- Jailbroken with **WinterBreak**; **KUAL** launches shell scripts from `documents/`.
- On-device homebrew binaries live in **`/mnt/us/libkh/bin/`**:
  - **`fbink`** (v1.25.0) — draws text/shapes to the framebuffer.
  - **`evgrab`** — *custom* tool (in this repo at `bin/evgrab`) that does `EVIOCGRAB` on an input device and streams events as `LABEL type code value`. Lets us own touch/buttons **without** stopping the Kindle framework. Cross-compiled with zig: `python3 -m ziglang cc -target arm-linux-musleabihf -mcpu=cortex_a7 -static -O2 -Wl,-s`.

### Framebuffer

- Native panel **1264×1680** portrait, **8bpp** grayscale (Y8), line length (stride) **1280 bytes**, total fb mem 4,587,520 bytes (multiple buffers).
- **Native rotation is 2** (upside-down) and the framework **auto-rotates** via the accelerometer.
- The remote forces **`rotate=1`** (landscape, 1680×1264) via `/sys/class/graphics/fb0/rotate` and **disables auto-rotate** (see gotchas).

### Input devices (`/proc/bus/input/devices`)

| event | device | use |
|-------|--------|-----|
| event0 | snvs-powerkey | power button |
| event2/3 | hall sensors | cover/usb |
| event4 | gpio-keys | **page buttons** — codes **104** and **109** |
| event5/6 | max44009 | ambient light sensor |
| event7 | **bma2x2** | **accelerometer** (auto-rotate) |
| event8 | bma_interrupt | accelerometer motion irq |
| event9 | **cyttsp5_mt** | **touchscreen** (multitouch protocol B) |

Touch events we use: type1 code330 = `BTN_TOUCH`; type3 code53 = `ABS_MT_POSITION_X`; code54 = `ABS_MT_POSITION_Y`.

### Touch → screen mapping (landscape, `rotate=1`)

Derived from a 3-point calibration and verified against live taps:

```
lx = ty            # landscape X  (0..1680) = raw touch Y (code54)
ly = 1258 - tx     # landscape Y  (0..1264) = 1258 - raw touch X (code53)
```

---

## Jailbreak & device setup

How this Kindle got into a state where it can run our scripts, start to finish. The
authoritative, always-current reference is the **Kindle Modding wiki**:
<https://kindlemodding.org> — check it before following anything below, because tools
and firmware compatibility move.

### 1. Find the firmware version
`Settings → Menu → Device Info` shows **Firmware Version**. Ours is **5.14.3.0.1**.
The firmware version is what decides which jailbreak you can use.

### 2. Pick the jailbreak by firmware
- **WinterBreak** (by HackerDude, released Jan 1 2025) — works on Kindle 5 and up,
  firmware **≤ 5.18.0.1.0.1**. This is what we used (5.14.3.0.1 is comfortably in range).
- Firmware **5.18.1+** → use **AdBreak** instead.
- Blacklisted/unregistered or very old devices → **Legacy** jailbreaks (firmware
  below 5.16.2.1.1). `WinterBreak2` is a browser-based variant for firmware < 5.16.4.

### 3. Run WinterBreak
Needs a **registered** Kindle with a saved Wi-Fi network, plus a PC. Summary (follow
the wiki for exact current steps):
1. Turn on **Airplane Mode**, then **reboot**.
2. Plug into the PC and extract `WinterBreak.tar.gz` to the **root** of the Kindle's storage.
3. Open the **Kindle Store** — the exploit fires and installs the jailbreak.
4. Install the **Hotfix**, then **KUAL** (Kindle Unified Application Launcher) and
   **MRPI** (runs `mrpackages` to install KUAL extensions).

### 4. Stop it from auto-updating (important — an OTA update can wipe the jailbreak)
WinterBreak already blocks OTA for you, but we belt-and-suspendered it:
- **Rename OTA Binaries** — install the `renameotabin` KUAL extension, then KUAL →
  *Rename OTA Binaries* (the ≥ 5.11.x method). Neuters the updater.
- **Delete stray update files** — remove anything named `update.bin.tmp.partial`
  or ending in `.bin` from the Kindle root whenever it reappears.
- **Fill the storage** (the "make the memory full" trick) — a firmware update needs a
  few hundred MB free to download and unpack, so load the Kindle with files until only
  ~**20–90 MB** is free and it physically can't stage an update. Handy because we want
  Wi-Fi on (for Hue), so simply keeping Wi-Fi off isn't an option.

Refs: kindlemodding.org *"Disabling OTA Updates"* and *"Preventing Automatic Updates by
Filling Kindle Storage"*.

### 5. Tools we rely on (and where they came from)
- **KUAL** — the launcher that turns any `documents/` script with a `# Name:` line into
  a tappable menu entry. (MobileRead / kindlemodding.)
- **FBInk** by NiLuJe — the framebuffer text/graphics tool. Source:
  <https://github.com/NiLuJe/FBInk>. On the device at `/mnt/us/libkh/bin/fbink`.
- **evgrab** — *our own* input-grabber (`bin/evgrab` here), cross-compiled for the
  Kindle's ARM core (see the zig command at the top of this README).
- **KOReader** (optional companion that bundles fbink + a fuller Linux userland):
  <https://github.com/koreader/koreader>.

> Safety: this is all for **your own device**. A wrong firmware/jailbreak combo can
> soft-brick a Kindle, so match the version on kindlemodding.org first, and keep a
> firmware backup if you can.

---

## Claude Hue — the remote

A single KUAL script, **`kindle/Claude Hue.sh`**. What it does:

- **Rooms** across the top bar (`Living Room  Office  Bedroom`) — tap a name to switch; current room shown in `[brackets]`.
- **Per-lamp rows**: tap the **name** to toggle on/off; tap the **20-segment brightness bar** to set dim level (the `O` marks the level). Multi-bulb fixtures are merged into one control (e.g. "Black Spot" = 3 bulbs).
- **All Lights** row: `[ ON ] / [ OFF ]` switches every lamp **in the current room** at once; the rows above update to match.
- **Page buttons**: **104 = exit**, **109 = toggle the Kindle reading light** (frontlight via `lipc-set-prop com.lab126.powerd flIntensity`).
- Full-width **separator rules** frame the header and the All Lights row.
- **Instant updates**: light state is cached so only the changed row repaints (no full redraw on a toggle).

### Hue API

- Bridge at **10.0.0.177**, Hue **v2 CLIP API** over HTTPS (`curl -sk`), header `hue-application-key: <KEY>`.
- Secrets on-device (NOT in the repo): `/mnt/us/claude-hue-key.txt`, `/mnt/us/claude-hue-ip.txt`.
- Toggle: `PUT /clip/v2/resource/light/<uuid>  {"on":{"on":true|false}}`.
- Brightness: `PUT … {"on":{"on":true},"dimming":{"brightness":<0-100>}}`.
- Room/lamp names + UUIDs are in **`screens/hue-data.json`** (real bridge data, no secrets). `kindle/Claude Hue.sh`'s `controls()` function is generated from it.

### Robustness (why it never bricks the device)

- **Never stops the framework.** Stopping/pausing `cvm` makes `lab126_gui_monitor` restart it → `SFT_PRSTRT` reboot (MAX_RESTARTS=3; HW watchdog `imx2-wdt` = 60s). We **grab input** instead and set `preventScreenSaver 1`.
- **Auto-rotate disabled** so turning the device can't thrash the framebuffer: `lipc-set-prop -i com.lab126.winmgr.ligl enable_accel 0` **and** grab event7/event8.
- **Framebuffer console disabled** (`/sys/class/vtconsole/vtcon*/bind` → 0) plus `exec >/dev/null 2>&1`, so stray output never bleeds onto the screen.
- **Hard auto-exit after 300s** that restores everything (accel, console, rotate) and `kill -KILL`s — so a bad build self-heals in ≤5 min instead of hanging.
- **Flash-clear** (`fbink -f -c`) at start wipes e-ink ghosting.

---

## FBInk gotchas (this build — learned the hard way)

These cost the most debugging time; heed them:

- **Text that starts with `-` must be preceded by `--`.** FBInk parses a dash-leading argument as options. The dim bars (`----O----`) and divider lines drew *nothing* until we added `--` before the text. Always: `fbink … -x N -- "text"`.
- **`-X` (pixel h-offset) dumps the help text** to the framebuffer in this build. Use `-x` (character column). `-Y` (pixel v-offset) is fine.
- **`-C` / `-B` (color) flags dump help** too. Don't use them; mark state with text instead.
- **`-h` means `--help`**, not highlight.
- **`-e` segfaults.** Avoid.
- **`-E`** prints `lastRect_Left/Top/Width/Height` to stdout for `eval` — used to measure pixel extents (bar width, divider width).
- No rotate flag — use the `/sys` file.
- **`IFS` scope**: `IFS='|'; for r in $ROOMS` leaves `IFS='|'` active in the loop body, so `$FONT` (`-F TERMINUS`, contains a space) stops splitting → FBInk gets one mangled arg and draws nothing. Split with `set -- $ROOMS` then restore `IFS` *before* drawing.

---

## Deploy workflow (current: cloud Claude + file bridge)

The Kindle is **either** a USB drive (host can write files) **or** running its own scripts — never both. So each iteration:

1. Edit `kindle/Claude Hue.sh`, commit, push.
2. Kindle mounted as USB drive at **`/Volumes/Kindle`** → copy to `/Volumes/Kindle/documents/Claude Hue.sh`.
   - **GitHub raw CDN lags on `main`.** Fetch by commit hash to bypass the cache:
     `https://raw.githubusercontent.com/romanwild-maker/kindle-display/<sha>/kindle/Claude%20Hue.sh`
   - Verify with `md5sum` before trusting it.
3. **Eject** the drive → on the Kindle, tap **Claude Hue** in KUAL → it runs.
4. Test. The script writes a log to `/mnt/us/claude-hue.log` and (on debug builds) screenshots to `/mnt/us/claude-fb-*.raw.gz` (8bpp, stride 1280 — `rotate 90/180` to view).
5. Exit (page button) → the Kindle re-mounts as USB → back to step 1.

### Deploy workflow (local Claude Code CLI — the better way)

Run Claude Code **on the Mac** (`cd ~/kindle-display && claude`) and it has a real shell: write straight to `/Volumes/Kindle/documents/`, then **`diskutil eject /Volumes/Kindle`** itself. No manual eject. The only remaining manual step is the one **tap** on the Kindle's touchscreen (can't automate the device's own screen).

---

## Repo layout

```
kindle/Claude Hue.sh     the live Hue remote (KUAL script)   <-- the main artifact
screens/hue-data.json    rooms, merged controls, light UUIDs (no secrets)
bin/evgrab               ARM static input-grab binary (deployed to /mnt/us/libkh/bin/)
build.py, render.py,     daily-display pipeline (HTML -> greyscale PNG via Actions)
template.html, site/
gen_hue.py               helper for the Hue data
docs/                    spec / next-steps notes
```

---

## Status & ideas for next

**Done:** rooms, per-lamp on/off, tappable brightness bars, per-room All Lights, reading-light button, exit button, stable landscape rendering, no-reboot robustness.

**Possible next:**
- Tap-and-hold a lamp to dim (press-and-hold gesture) as an alternative to the bar.
- Auto-brightness of the reading light from the ambient light sensor (event5/6, max44009).
- The original **two-mode appliance**: a boot selection screen → **Daily Display** or **Hue Control**, with the page buttons switching modes.
- Wake-on-button sleep model so the remote can sit idle on battery and wake on a button press.
- Fully hands-free deploy via a Wi-Fi "dead-drop" (Kindle polls GitHub for new code) — removes the eject/tap loop entirely.
