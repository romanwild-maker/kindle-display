# Kindle e-ink appliance — build spec

Spec for the next build session. Read this first. Written 2026-12-31.

## 0. Goal
Turn Roman's jailbroken Kindle Oasis into an always-on e-ink appliance with two modes,
chosen from a boot selector and driven by the two physical page-turn buttons:
- **Daily Display** — date, weather, a daily thought from Claude.
- **Hue Control** — a per-room Philips Hue remote.
Plus: a clean appliance mode (no Amazon UI), auto-brightness from the light sensor, and a
low-power "wake-on-button, then touch" model for the remote.

## 1. Current state (confirmed on the device, 2026-12-31)
- Device in use: Oasis 2nd-gen (2017), 9th-generation Kindle, firmware 5.14.3.0.1. A 3rd-gen
  Oasis (S8IN4O) is the spare. Jailbroken with WinterBreak; scripts run from the library.
- Capabilities: `eips` yes, `fbink` no (use eips), `curl` yes (HTTPS OK), `setsid` yes.
- Front light: full control, range 0-24, via `lipc-set-prop com.lab126.powerd flIntensity`;
  `flAuto` is Amazon's own auto-brightness (we set it 0 and drive the light ourselves).
- Ambient light: `lipc-get-prop com.lab126.powerd alsLux` (also max44009 in sysfs). ~3 lux was
  the room reading during testing.
- Screen: 1264x1680 native portrait, 8-bit greyscale, 300 DPI. We author at 1680x1264 landscape
  and rotate to `-left` (1264x1680) for display.
- Pipeline: HTML lives in the repo -> GitHub Actions (headless Chrome + Pillow) renders greyscale
  PNGs and publishes to GitHub Pages -> Kindle shell scripts `curl` the PNG and draw it with
  `eips`. The device runs shell only; no HTML engine on the Kindle.
- Live and working: the daily display. Repo: `romanwild-maker/kindle-display` (public).

## 2. Repo layout
- `build.py` — builds the daily page from `template.html` + `thought.json` + live weather.
- `render.py` — renders HTML screens to greyscale PNGs (+ left/right rotations): display, menu, hue.
- `screens/` — `menu.html`, `hue.html` (per-room remote with room tabs), `daily_console.html`,
  `daily_minimal.html` (the two daily aesthetics).
- `kindle/` — device scripts: `Claude Display.sh`, `Claude Light.sh`, `Claude Input Probe.sh`,
  `Claude Kindle.sh` (the two-mode appliance launcher), `cycle.sh`, `hue.sh`.
- `.github/workflows/publish.yml` — build + render + copy `cycle.sh` into the published site.
- `docs/` — `next-steps.md`, `spec.md` (this file).

## 3. Plan for tomorrow, in order
**A. New MacBook.** Roman ordered a personal MacBook. Install the Claude desktop app and connect
the working folder so files can be copied to the Kindle and logs read directly over the device
bridge, instead of dictating Terminal commands. Removes the work-Mac concern.

**B. Input probe.** Copy `Claude Input Probe.sh` to `/mnt/us/documents`, run it, tap the four
screen corners then press each page button twice, send back `claude-input.txt`. Decode from it:
the touch device (zforce) and its event number, the ABS_X/ABS_Y ranges (for touch-zone mapping),
and the two page-button key codes -> set `CODE_A` / `CODE_B` in `Claude Kindle.sh`. Also confirm
which button wakes the device from suspend.

**C. Aesthetic decision.** Roman picks Console (A) or Minimal (B) for the daily display. Apply the
chosen look across daily + menu + hue so it reads as one device. Wire the theme into the daily
page build.

**D. Appliance mode on device.** Run `Claude Kindle.sh`; confirm stopping/starting `lab126_gui`
and `framework` works and restores on restart; confirm the boot selector, mode switching, the
auto-light toggle button, and the back-to-menu button.

**E. Hue pairing + discovery.** Find the bridge IP; press the bridge button; `sh hue.sh pair`;
paste the key; `sh hue.sh lights` and `groups` to discover the real rooms and lamp names from the
bridge. Populate the room tabs and per-room tiles automatically from that data (do NOT hand-enter
names). Choose v1 vs CLIP v2 by what the bridge answers (prefer v2 over HTTPS; v1 for old round
bridges). Bridge now requires HTTPS -> `curl -k`.

**F. Hue control wiring.** Map touch zones (tiles, tabs, the stripe bar) to light UUIDs. Tap a
tile = toggle that bulb (confirm with Roman: tap-to-toggle vs tap-and-hold-to-dim). Tap a tab =
switch room. Implement wake-then-touch: Hue mode allows sleep; a hardware-button press wakes the
device; the waking press is read as input; touch acts; re-sleep after a short idle.

**G. Power.** Confirm sleep/wake; read the battery log to get real drain numbers; settle
plugged-in vs battery per mode.

**H. Content + schedule.** Roman decides what the Daily Display shows and the cadence; set up the
morning thought (time + language). Calendar stays out until there is a private (non-public) setup.

## 4. Open questions for Roman
- Console vs Minimal for the daily display.
- Lamp tiles: tap-to-toggle, or tap-and-hold to dim?
- Which physical button should be auto-light vs menu (confirm the mapping feels right).
- Daily display: plugged in (auto-light reacts continuously) or on battery (sleep + periodic refresh)?
- Morning thought: what time, and English or German?

## 5. Acceptance criteria
- Boots to the selector; a button press picks a mode; both modes render correctly in landscape in
  the chosen theme.
- Auto-light follows the room; one button toggles it.
- Hue: real rooms and lamps discovered from the bridge; tapping a tile toggles the actual bulb;
  wake-then-touch works; the remote lasts a useful time on battery.
- Restarting the Kindle cleanly exits appliance mode.

## 6. Reference
- Copy scriptlets (without the bridge): for each, `curl -fLo "/mnt/us/documents/<name>"`
  `"https://raw.githubusercontent.com/romanwild-maker/kindle-display/main/kindle/<name>"`.
  With the MacBook + bridge connected, copy directly instead.
- Hue: `sh hue.sh pair` | `lights` | `groups` | `scenes`.
- Publish: push to `main` -> Actions renders and deploys Pages. (If the deploy step flakes with a
  Pages/Actions incident, re-run it; the build/render steps are unaffected.)
- Exit appliance mode: restart the Kindle.

## 7. Notes
- Keep the storage filler files until everything is stable. OTA updates are blocked by the
  jailbreak. The public repo runs on the Kindle, so keep GitHub 2FA on.
- The console theme is an original design, not a copy of Star Trek's LCARS.
