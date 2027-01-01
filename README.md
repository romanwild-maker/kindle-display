# kindle-display

An e-ink page for a Kindle Oasis: date, weather and a daily thought from Claude.

- `thought.json`: the daily text
- `template.html`: layout
- `build.py`: settings (place, unit, refresh) and page builder
- `render.py`: turns the page into pictures for the jailbroken Kindle
- `kindle/`: scripts for the Kindle. `Claude Test.sh` and `Claude Display.sh` go in its `documents` folder; `cycle.sh` is fetched from here automatically
- `.github/workflows/publish.yml`: rebuilds and publishes hourly and on every change

- `kindle/Claude Light.sh`: auto-brightness from the light sensor (opt-in)
- `kindle/Claude Input Probe.sh`: identifies touch and button inputs for the Hue remote
- `kindle/hue.sh`: Philips Hue control over the local network (draft)
- `docs/next-steps.md`: state and plan

Everything here is public, so no calendar or personal details.
Weather data by [Open-Meteo](https://open-meteo.com/).
