# Next steps

## What works (confirmed on the device, 2026-12-31)
- Jailbroken (WinterBreak), scripts run from the library.
- Drawing: `eips` present (fbink absent, not needed).
- Internet: `curl` reaches the GitHub Pages site (HTTPS).
- Front light: full control, range 0-24 (`lipc-set-prop com.lab126.powerd flIntensity`).
- Ambient light sensor: `lipc-get-prop com.lab126.powerd alsLux` (also max44009 in sysfs).
- Screen: 1264x1680 native portrait, 8-bit greyscale, 300 DPI.

## Display project
- `Claude Display.sh` shows the page full-screen, keeps it awake, pulls `cycle.sh` every 15 min.
- `Claude Light.sh` (new): auto-brightness from the sensor. Opt-in; tune the lux->level curve.
- To do together: appliance mode (hide the Amazon UI while displaying), power test on battery, content.

## Hue remote project
- Local only: the Kindle talks straight to the Bridge, never the cloud.
- API: both v1 and CLIP v2 work; bridge now wants HTTPS (self-signed -> curl -k). v2 is header-auth; very old round bridges are v1 only.
- Input: touchscreen is a "zforce" input device at a non-fixed event number (scan and match by name); the framework must be paused to take over touch. Two physical page-turn buttons are also readable -> simplest first version.
- To do tomorrow:
  1. Find Bridge IP, press its button, run `sh hue.sh pair`, paste key into `hue.sh`.
  2. Run `sh hue.sh lights` and send Claude the output to get light UUIDs.
  3. Run `Claude Input Probe.sh`, tap corners + press buttons, send `claude-input.txt` to map inputs.
  4. Decide MVP: physical-button toggle (simple) vs. touch-zone panel (richer).

## Appliance launcher (new, built 2026-12-31)
- `Claude Kindle.sh`: starts into a menu, then Daily Display or Hue Control; restart to exit.
- Menu/Hue screens are rendered images (menu-left.png, hue-left.png), readable in landscape.
- Open tomorrow: confirm the two page-button codes from the input probe (CODE_MODE / CODE_ACT),
  then wire Hue Control to real lights. Also test appliance on/off (stop/start framework) on device.
