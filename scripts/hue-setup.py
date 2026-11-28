#!/usr/bin/env python3
"""Pair the dashboard with a Philips Hue bridge and choose which lights it may control.

Writes hue.json (next to shell.qml, permissions 600) with:
  - bridge:        the bridge's local IP
  - key:           an API key issued by the bridge (needs the link button)
  - allowedLights: hardware uniqueids of the ONLY lights the dashboard may touch

Usage: python3 scripts/hue-setup.py [bridge-ip]
Everything stays on your local network; nothing goes through the Hue cloud.
"""
import json
import os
import shutil
import subprocess
import sys
import time
import urllib.request

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(os.path.dirname(HERE), "hue.json")


def http(method, url, body=None):
    data = json.dumps(body).encode() if body is not None else None
    req = urllib.request.Request(url, data=data, method=method)
    with urllib.request.urlopen(req, timeout=5) as r:
        return json.load(r)


def discover():
    """Find a bridge via mDNS (avahi), if available."""
    if shutil.which("avahi-browse"):
        try:
            out = subprocess.run(["avahi-browse", "-rpt", "_hue._tcp"], capture_output=True, text=True, timeout=8).stdout
            for line in out.splitlines():
                f = line.split(";")
                if f[0] == "=" and f[2] == "IPv4":
                    return f[7]
        except (subprocess.TimeoutExpired, IndexError):
            pass
    return None


def main():
    bridge = sys.argv[1] if len(sys.argv) > 1 else discover()
    if not bridge:
        bridge = input("Bridge IP address (see the Hue app > Settings > Bridges): ").strip()
    cfg = http("GET", f"http://{bridge}/api/config")
    print(f"Bridge: {cfg.get('name')} ({cfg.get('modelid')}) at {bridge}")

    print("\nPress the round link button on top of the bridge now (waiting up to 60 s)...")
    key = None
    for _ in range(30):
        res = http("POST", f"http://{bridge}/api", {"devicetype": "xeneon-edge#dashboard"})
        if res and "success" in res[0]:
            key = res[0]["success"]["username"]
            break
        time.sleep(2)
    if not key:
        sys.exit("No button press detected. Run the script again.")
    print("Paired.\n")

    lights = http("GET", f"http://{bridge}/api/{key}/lights")
    groups = http("GET", f"http://{bridge}/api/{key}/groups")
    room_of = {lid: g["name"] for g in groups.values() if g.get("type") == "Room" for lid in g.get("lights", [])}
    ids = sorted(lights, key=lambda i: (room_of.get(i, "~"), lights[i]["name"]))
    for n, lid in enumerate(ids, 1):
        L = lights[lid]
        print(f"  {n:2d}. {L['name']:<28} {L.get('productname', L['type']):<26} room: {room_of.get(lid, '-')}")

    print("\nOnly the lights you pick here can ever be controlled by the dashboard.")
    picks = input("Numbers of YOUR lights, comma-separated (e.g. 1,3): ")
    chosen = [ids[int(p) - 1] for p in picks.replace(" ", "").split(",") if p.isdigit() and 0 < int(p) <= len(ids)]
    if not chosen:
        sys.exit("No lights chosen; nothing written.")

    allowed = {lights[lid]["uniqueid"]: f"{lights[lid]['name']} ({lights[lid].get('productname', '')})" for lid in chosen}
    old = os.umask(0o077)
    try:
        with open(OUT, "w") as f:
            json.dump({"bridge": bridge, "key": key, "allowedLights": allowed}, f, indent=4)
    finally:
        os.umask(old)
    os.chmod(OUT, 0o600)
    print(f"\nWrote {OUT} (private, never commit it). Allowed: {', '.join(allowed.values())}")
    print("Restart the dashboard: qs kill -c edge; qs -c edge -n -d")


if __name__ == "__main__":
    main()
