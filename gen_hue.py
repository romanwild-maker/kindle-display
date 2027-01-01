"""Generate the Hue room screen(s) from the bridge dump, in the minimalist style.
Reads the staged claude-hue.txt, writes screens/hue-data.json (names+UUIDs, no secrets)
and screens/hue.html for a chosen active room."""
import json, re, os, sys, html

SRC = "/mnt/user-data/uploads/Kindle/claude-hue.txt"
HERE = os.path.dirname(os.path.abspath(__file__))

txt = open(SRC, encoding="utf-8", errors="replace").read()
sec, cur, buf = {}, "head", []
for line in txt.splitlines():
    m = re.match(r'=== (.+?) ===', line)
    if m: sec[cur]="\n".join(buf); cur=m.group(1); buf=[]
    else: buf.append(line)
sec[cur]="\n".join(buf)
def load(n):
    try: return json.loads(sec.get(n,"").strip())
    except: return None
rooms_j, lights_j, devices_j = load("ROOMS (v2)"), load("LIGHTS (v2)"), load("DEVICES (v2)")

light_by_dev={}
for l in (lights_j or {}).get("data",[]):
    o=l.get("owner",{}).get("rid")
    light_by_dev[o]={"id":l["id"],"name":l.get("metadata",{}).get("name","?"),
        "on":l.get("on",{}).get("on"),
        "bri":round(l.get("dimming",{}).get("brightness",0)) if l.get("dimming") else None}

rooms=[]
for r in (rooms_j or {}).get("data",[]):
    lights=[]
    for ch in r.get("children",[]):
        if ch["rtype"]=="device" and ch["rid"] in light_by_dev:
            lights.append(light_by_dev[ch["rid"]])
    grp=next((s["rid"] for s in r.get("services",[]) if s["rtype"]=="grouped_light"), None)
    rooms.append({"name":r["metadata"]["name"],"id":r["id"],"group":grp,"lights":lights})

# order: Living Room, Bedroom, Office, Balcony, then others; drop empty rooms from tabs
order=["Living Room","Bedroom","Office","Balcony"]
rooms.sort(key=lambda r: (order.index(r["name"]) if r["name"] in order else 99, r["name"]))
tab_rooms=[r for r in rooms if r["lights"]]

json.dump({"rooms":rooms}, open(os.path.join(HERE,"screens","hue-data.json"),"w"), indent=1)

def esc(s): return html.escape(s)
def render_room(active_name):
    room=next(r for r in tab_rooms if r["name"]==active_name)
    tabs="".join(f'<div class="tab{" active" if r["name"]==active_name else ""}">{esc(r["name"])}</div>'
                 for r in tab_rooms)
    lights=room["lights"]
    strip=[l for l in lights if "strip" in l["name"].lower()]
    rest=[l for l in lights if l not in strip]
    import re as _re
    rest.sort(key=lambda l:[int(t) if t.isdigit() else t.lower() for t in _re.split(r"(\d+)", l["name"])])
    def tile(l, big=False):
        on=l["on"]; dot='<span class="dot"></span>' if on else '<span class="dot off"></span>'
        if on and l["bri"] is not None:
            body=f'<div class="bar"><div class="fill" style="width:{l["bri"]}%"></div></div>'
        else:
            body='<div class="state">Off</div>'
        cls="tile big" if big else "tile"+("" if on else " off")
        return f'<div class="{cls}"><div class="rn">{dot}{esc(l["name"])}</div>{body}</div>'
    stripe_html=""
    for l in strip:
        dot='<span class="dot"></span>' if l["on"] else '<span class="dot off"></span>'
        w=l["bri"] if (l["on"] and l["bri"]) else 0
        stripe_html+=(f'<div class="stripe"><div class="lab"><div class="nm">{esc(l["name"])}</div></div>'
                      f'{dot}<div class="bar"><div class="fill" style="width:{w}%"></div></div></div>')
    n=len(rest); cols=2 if n<=4 else 3
    tiles="".join(tile(l) for l in rest)
    out=f'''<!DOCTYPE html><html><head><meta charset="utf-8"><style>
html,body{{height:100%;margin:0;background:#fff;color:#111;font-family:Bookerly,Georgia,serif}}
*{{box-sizing:border-box}}
.wrap{{position:absolute;top:50px;left:54px;right:54px;bottom:50px;display:flex;flex-direction:column}}
.tabs{{display:flex;gap:30px;margin-bottom:30px;border-bottom:2px solid #111}}
.tab{{font-size:31px;padding:0 4px 18px;color:#9a9a9a;position:relative}}
.tab.active{{color:#111}}
.tab.active:after{{content:"";position:absolute;left:0;right:0;bottom:-2px;height:6px;background:#111}}
.stripe{{display:flex;align-items:center;gap:26px;padding:20px 4px;border-bottom:1px solid #d8d8d8;margin-bottom:10px}}
.stripe .lab{{min-width:320px}} .stripe .nm{{font-size:34px}}
.dot{{width:17px;height:17px;border-radius:50%;background:#111;display:inline-block;margin-right:13px;vertical-align:middle}}
.dot.off{{background:#fff;border:2px solid #bdbdbd}}
.stripe .bar{{flex:1;height:14px;border:1px solid #111;border-radius:8px;overflow:hidden}}
.bar .fill{{height:100%;background:#111}}
.grid{{display:grid;grid-template-columns:repeat({cols},1fr);gap:0;flex:1}}
.tile{{padding:26px 14px;display:flex;flex-direction:column;border-bottom:1px solid #d8d8d8}}
.tile:not(:nth-child({cols}n)){{border-right:1px solid #d8d8d8}}
.tile .rn{{font-size:30px}} .tile .state{{margin-top:8px;font-size:22px;color:#888;letter-spacing:1px}}
.tile .bar{{margin-top:auto;height:13px;border:1px solid #111;border-radius:8px;overflow:hidden}}
.tile.off .rn{{color:#9a9a9a}}
</style></head><body><div class="wrap">
<div class="tabs">{tabs}</div>
{stripe_html}
<div class="grid">{tiles}</div>
</div></body></html>'''
    return out

open(os.path.join(HERE,"screens","hue.html"),"w").write(render_room("Living Room"))
print("rooms with lights:", [r["name"] for r in tab_rooms])
print("wrote screens/hue.html (Living Room) and screens/hue-data.json")
