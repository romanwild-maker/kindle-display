"""Builds site/index.html from thought.json plus live weather. Standard library only."""
import datetime, html, json, os, sys, urllib.request
from zoneinfo import ZoneInfo

# ---- Settings you may want to change ----
LAT, LON = 37.4, -122.1          # rounded on purpose: this repo is public
TIMEZONE = "America/Los_Angeles"
UNIT = "fahrenheit"              # or "celsius"
REFRESH_MINUTES = 30             # how often the Kindle looks for a new page
# -----------------------------------------

WEATHER = {0: "Clear", 1: "Mostly clear", 2: "Partly cloudy", 3: "Cloudy",
           45: "Fog", 48: "Fog", 51: "Light drizzle", 53: "Drizzle", 55: "Drizzle",
           56: "Icy drizzle", 57: "Icy drizzle", 61: "Light rain", 63: "Rain",
           65: "Heavy rain", 66: "Icy rain", 67: "Icy rain", 71: "Light snow",
           73: "Snow", 75: "Heavy snow", 77: "Snow", 80: "Showers", 81: "Showers",
           82: "Heavy showers", 85: "Snow showers", 86: "Snow showers",
           95: "Thunderstorm", 96: "Thunderstorm", 99: "Thunderstorm"}
HERE = os.path.dirname(os.path.abspath(__file__))


def get_weather():
    url = ("https://api.open-meteo.com/v1/forecast?latitude=%s&longitude=%s"
           "&current=temperature_2m,weather_code"
           "&daily=temperature_2m_max,temperature_2m_min,precipitation_probability_max"
           "&temperature_unit=%s&timezone=%s&forecast_days=1") % (LAT, LON, UNIT, TIMEZONE)
    try:
        with urllib.request.urlopen(url, timeout=20) as r:
            return parse_weather(json.load(r))
    except Exception as e:       # the page should still build without weather
        print("Weather unavailable:", e, file=sys.stderr)
        return None


def parse_weather(d):
    day = d["daily"]
    return {"now": round(d["current"]["temperature_2m"]),
            "sky": WEATHER.get(d["current"]["weather_code"], ""),
            "high": round(day["temperature_2m_max"][0]),
            "low": round(day["temperature_2m_min"][0]),
            "rain": day["precipitation_probability_max"][0] or 0}


def render(thought, weather, now):
    text = thought["text"].strip()
    size = "1.9" if len(text) < 90 else "1.55" if len(text) < 170 else "1.25"
    right = ""
    if weather:
        right = ('<div class="big">%(now)d&deg; %(sky)s</div>'
                 '<div class="small">High %(high)d&deg; &nbsp;Low %(low)d&deg; '
                 '&nbsp;Rain %(rain)d%%</div>') % weather
    with open(os.path.join(HERE, "template.html"), encoding="utf-8") as f:
        page = f.read()
    for key, value in {
        "{{WEEKDAY}}": now.strftime("%A"),
        "{{DATE}}": "%d %s" % (now.day, now.strftime("%B")),
        "{{WEATHER}}": right,
        "{{SIZE}}": size,
        "{{UPDATED}}": now.strftime("%H:%M"),
        "{{REFRESH_MS}}": str(REFRESH_MINUTES * 60000),
        "{{THOUGHT}}": html.escape(text),
    }.items():
        page = page.replace(key, value)
    return page


if __name__ == "__main__":
    with open(os.path.join(HERE, "thought.json"), encoding="utf-8") as f:
        thought = json.load(f)
    page = render(thought, get_weather(), datetime.datetime.now(ZoneInfo(TIMEZONE)))
    out = os.path.join(HERE, "site")
    os.makedirs(out, exist_ok=True)
    with open(os.path.join(out, "index.html"), "w", encoding="utf-8") as f:
        f.write(page)
    print("Built site/index.html")
