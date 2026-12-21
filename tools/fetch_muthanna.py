"""يسحب مواقع قضاء السماوة (المثنى) من OpenStreetMap ويكتبها بـ data/muthanna_places.json"""
import json, os, sys, time, urllib.parse, urllib.request

FILTERS = """
  nwr{a}["place"~"^(city|town|village|hamlet|suburb|neighbourhood|quarter|locality)$"]["name"];
  nwr{a}["amenity"~"^(hospital|university|college|bus_station)$"]["name"];
  nwr{a}["aeroway"="aerodrome"]["name"];
  nwr{a}["railway"="station"]["name"];
"""
# قضاء السماوة (الحدود الإدارية من OSM)
Q_AREA = ('[out:json][timeout:240];\n'
          'area["boundary"="administrative"]["admin_level"="6"]["name"~"السماوة|Samawah|Samawa"]->.a;\n'
          '(' + FILTERS.format(a="(area.a)") + ');\nout center tags;')
# احتياط إذا ما انلكت الحدود: مستطيل تقريبي حول قضاء السماوة
Q_BBOX = ('[out:json][timeout:240];\n'
          '(' + FILTERS.format(a="(30.9,44.9,31.7,45.8)") + ');\nout center tags;')
ENDPOINTS = [
    "https://overpass-api.de/api/interpreter",
    "https://overpass.kumi.systems/api/interpreter",
]


def fetch(query):
    data = urllib.parse.urlencode({"data": query}).encode()
    last = None
    for ep in ENDPOINTS:
        for _ in range(2):
            try:
                req = urllib.request.Request(ep, data=data, headers={"User-Agent": "obra-places/0.1"})
                with urllib.request.urlopen(req, timeout=300) as r:
                    return json.load(r)
            except Exception as e:  # noqa
                last = e
                time.sleep(10)
    sys.exit(f"Overpass failed: {last}")


def main():
    out, seen = [], set()
    elements = fetch(Q_AREA).get("elements", [])
    if not elements:
        print("area not found, using bbox fallback")
        elements = fetch(Q_BBOX).get("elements", [])
    for e in elements:
        t = e.get("tags", {})
        name = t.get("name:ar") or t.get("name")
        lat = e.get("lat") or (e.get("center") or {}).get("lat")
        lon = e.get("lon") or (e.get("center") or {}).get("lon")
        if not name or lat is None or lon is None:
            continue
        kind = t.get("place") or t.get("amenity") or t.get("aeroway") or t.get("railway") or ""
        key = (name, kind, round(lat, 3), round(lon, 3))
        if key in seen:
            continue
        seen.add(key)
        out.append({"n": name, "t": kind, "lat": round(lat, 5), "lon": round(lon, 5)})
    if not out:
        sys.exit("No results; keeping the old file")
    out.sort(key=lambda x: (x["n"], x["t"]))
    os.makedirs("data", exist_ok=True)
    with open("data/muthanna_places.json", "w", encoding="utf-8") as f:
        json.dump({"count": len(out), "places": out}, f, ensure_ascii=False, separators=(",", ":"))
    print(f"saved {len(out)} places")


main()
