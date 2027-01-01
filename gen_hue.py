"""Generate the Hue room screen from the bridge dump, minimalist style.
Merges multi-bulb fixtures (names ending in a number, e.g. 'Black Spot 1/2/3')
into one control. Writes screens/hue-data.json (no secrets) and screens/hue.html."""
import json, re, os, html

SRC="/mnt/user-data/uploads/Kindle/claude-hue.txt"
HERE=os.path.dirname(os.path.abspath(__file__))
txt=open(SRC,encoding="utf-8",errors="replace").read()
sec,cur,buf={}, "head", []
for line in txt.splitlines():
    m=re.match(r'=== (.+?) ===',line)
    if m: sec[cur]="\n".join(buf); cur=m.group(1); buf=[]
    else: buf.append(line)
sec[cur]="\n".join(buf)
def load(n):
    try: return json.loads(sec.get(n,"").strip())
    except: return None
rooms_j,lights_j=load("ROOMS (v2)"),load("LIGHTS (v2)")

light_by_dev={}
for l in (lights_j or {}).get("data",[]):
    o=l.get("owner",{}).get("rid")
    light_by_dev[o]={"id":l["id"],"name":l.get("metadata",{}).get("name","?"),
        "on":l.get("on",{}).get("on"),
        "bri":round(l.get("dimming",{}).get("brightness",0)) if l.get("dimming") else None}

def controls_for(lights):
    """Merge lights sharing a '<base> <number>' name into one control."""
    groups={}; order=[]
    for l in lights:
        m=re.match(r'^(.*?)\s+(\d+)$', l["name"])
        base=m.group(1) if m else l["name"]
        if base not in groups: groups[base]=[]; order.append(base)
        groups[base].append(l)
    ctrls=[]
    for base in order:
        g=groups[base]
        if len(g)>1:
            ons=[x for x in g if x["on"]]
            bri=round(sum(x["bri"] or 0 for x in ons)/len(ons)) if ons else None
            ctrls.append({"name":base,"ids":[x["id"] for x in g],
                          "on":len(ons)>0,"bri":bri,"merged":len(g)})
        else:
            x=g[0]; ctrls.append({"name":x["name"],"ids":[x["id"]],
                          "on":x["on"],"bri":x["bri"],"merged":1})
    return ctrls

order=["Living Room","Bedroom","Office","Balcony"]
rooms=[]
for r in (rooms_j or {}).get("data",[]):
    lights=[light_by_dev[ch["rid"]] for ch in r.get("children",[])
            if ch["rtype"]=="device" and ch["rid"] in light_by_dev]
    grp=next((s["rid"] for s in r.get("services",[]) if s["rtype"]=="grouped_light"),None)
    rooms.append({"name":r["metadata"]["name"],"id":r["id"],"group":grp,
                  "controls":controls_for(lights)})
rooms.sort(key=lambda r:(order.index(r["name"]) if r["name"] in order else 99,r["name"]))
tab_rooms=[r for r in rooms if r["controls"]]
json.dump({"rooms":rooms},open(os.path.join(HERE,"screens","hue-data.json"),"w"),indent=1)

def esc(s): return html.escape(s)
def render_room(active):
    room=next(r for r in tab_rooms if r["name"]==active)
    tabs="".join(f'<div class="tab{" active" if r["name"]==active else ""}">{esc(r["name"])}</div>' for r in tab_rooms)
    ctrls=room["controls"]
    strip=[c for c in ctrls if "strip" in c["name"].lower()]
    rest=[c for c in ctrls if c not in strip]
    rest.sort(key=lambda c:[int(t) if t.isdigit() else t.lower() for t in re.split(r"(\d+)",c["name"])])
    stripe=""
    for c in strip:
        dot='<span class="dot"></span>' if c["on"] else '<span class="dot off"></span>'
        w=c["bri"] if (c["on"] and c["bri"]) else 0
        stripe+=(f'<div class="stripe"><div class="lab"><div class="nm">{esc(c["name"])}</div></div>'
                 f'{dot}<div class="bar"><div class="fill" style="width:{w}%"></div></div></div>')
    def tile(c):
        dot='<span class="dot"></span>' if c["on"] else '<span class="dot off"></span>'
        sub=f'<span class="mg">{c["merged"]} bulbs</span>' if c["merged"]>1 else ''
        if c["on"] and c["bri"] is not None:
            body=f'<div class="bar"><div class="fill" style="width:{c["bri"]}%"></div></div>'
        else: body='<div class="state">Off</div>'
        return f'<div class="tile{"" if c["on"] else " off"}"><div class="rn">{dot}{esc(c["name"])}{sub}</div>{body}</div>'
    n=len(rest); cols=2 if n<=4 else 3
    tiles="".join(tile(c) for c in rest)
    return f'''<!DOCTYPE html><html><head><meta charset="utf-8"><style>
html,body{{height:100%;margin:0;background:#fff;color:#111;font-family:Bookerly,Georgia,serif}}
*{{box-sizing:border-box}}
.wrap{{position:absolute;top:50px;left:54px;right:54px;bottom:50px;display:flex;flex-direction:column}}
.tabs{{display:flex;gap:30px;margin-bottom:30px;border-bottom:2px solid #111}}
.tab{{font-size:31px;padding:0 4px 18px;color:#9a9a9a;position:relative}}
.tab.active{{color:#111}} .tab.active:after{{content:"";position:absolute;left:0;right:0;bottom:-2px;height:6px;background:#111}}
.stripe{{display:flex;align-items:center;gap:26px;padding:20px 4px;border-bottom:1px solid #d8d8d8;margin-bottom:10px}}
.stripe .lab{{min-width:320px}} .stripe .nm{{font-size:34px}}
.dot{{width:17px;height:17px;border-radius:50%;background:#111;display:inline-block;margin-right:13px;vertical-align:middle}}
.dot.off{{background:#fff;border:2px solid #bdbdbd}}
.bar{{height:14px;border:1px solid #111;border-radius:8px;overflow:hidden}} .bar .fill{{height:100%;background:#111}}
.stripe .bar{{flex:1}}
.grid{{display:grid;grid-template-columns:repeat({cols},1fr);gap:0;flex:1}}
.tile{{padding:26px 16px;display:flex;flex-direction:column;border-bottom:1px solid #d8d8d8}}
.tile:not(:nth-child({cols}n)){{border-right:1px solid #d8d8d8}}
.tile .rn{{font-size:30px}} .tile .mg{{font-size:19px;color:#aaa;margin-left:12px}}
.tile .state{{margin-top:8px;font-size:22px;color:#888;letter-spacing:1px}}
.tile .bar{{margin-top:auto}} .tile.off .rn{{color:#9a9a9a}}
</style></head><body><div class="wrap">
<div class="tabs">{tabs}</div>
{stripe}<div class="grid">{tiles}</div>
</div></body></html>'''
open(os.path.join(HERE,"screens","hue.html"),"w").write(render_room("Living Room"))
for r in tab_rooms:
    print(r["name"],"->", [f'{c["name"]}({c["merged"]})' if c["merged"]>1 else c["name"] for c in r["controls"]])
