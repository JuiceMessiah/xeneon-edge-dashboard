#!/usr/bin/env python3
"""Stream running processes for the Edge dashboard as one JSON line every 2 s.

Read-only: walks /proc. Processes are grouped by executable name, resolved from
/proc/PID/exe (full name; /proc/PID/comm is cut at 15 chars), falling back to comm
when the exe isn't readable (other users' processes). CPU% is measured over the
interval (not ps's lifetime average) as a share of the whole CPU, like Windows'
Task Manager.
"""
import json
import os
import re
import sys
import time

INTERVAL = 2.0
CLK = os.sysconf("SC_CLK_TCK")
PAGE = os.sysconf("SC_PAGE_SIZE")
NCPU = os.cpu_count() or 1


def exe_name(pid, comm):
    try:
        target = os.readlink(f"/proc/{pid}/exe")
        name = os.path.basename(target.removesuffix(" (deleted)"))
        # versioned binaries (e.g. ".../versions/2.1.332") read better by their process name
        if not name or re.fullmatch(r"[\d._-]+", name):
            return comm
        return name
    except OSError:
        return comm


def pss(pid, rss):
    """Proportional set size: shared pages split between their users (falls back to RSS)."""
    try:
        with open(f"/proc/{pid}/smaps_rollup", "rb") as f:
            for line in f:
                if line.startswith(b"Pss:"):
                    return int(line.split()[1]) * 1024
    except OSError:
        pass
    return rss


def snapshot():
    procs = {}
    for entry in os.listdir("/proc"):
        if not entry.isdigit():
            continue
        try:
            with open(f"/proc/{entry}/stat", "rb") as f:
                data = f.read().decode(errors="replace")
            rp = data.rindex(")")  # comm may contain spaces/parens
            comm = data[data.index("(") + 1:rp]
            fields = data[rp + 2:].split()
            ticks = int(fields[11]) + int(fields[12])  # utime + stime
            start = int(fields[19])  # start time: guards against pid reuse
            rss = int(fields[21]) * PAGE
            if rss == 0:
                continue  # kernel threads
            pid = int(entry)
            procs[pid] = (comm, start, ticks, pss(pid, rss))
        except (OSError, ValueError, IndexError):
            continue
    return procs


def main():
    names = {}  # (pid, start) -> resolved name (exe lookups are cached per process)
    prev = snapshot()
    prev_t = time.monotonic()
    while True:
        time.sleep(INTERVAL)
        cur = snapshot()
        now = time.monotonic()
        dt = max(0.1, now - prev_t)
        groups = {}
        live = set()
        for pid, (comm, start, ticks, rss) in cur.items():
            key = (pid, start)
            live.add(key)
            if key not in names:
                names[key] = exe_name(pid, comm)
            name = names[key]
            old = prev.get(pid)
            dticks = ticks - old[2] if old and old[1] == start else 0
            cpu = max(0.0, dticks / CLK / dt / NCPU * 100)
            g = groups.setdefault(name, {"name": name, "count": 0, "mem": 0, "cpu": 0.0, "members": []})
            g["count"] += 1
            g["mem"] += rss
            g["cpu"] += cpu
            g["members"].append({"pid": pid, "comm": comm, "mem": rss, "cpu": round(cpu, 1)})
        for k in list(names):
            if k not in live:
                del names[k]
        out = []
        for g in groups.values():
            g["cpu"] = round(g["cpu"], 1)
            g["members"].sort(key=lambda m: m["mem"], reverse=True)
            out.append(g)
        sys.stdout.write(json.dumps({"total": len(cur), "groups": out}) + "\n")
        sys.stdout.flush()
        prev, prev_t = cur, now


if __name__ == "__main__":
    try:
        main()
    except (BrokenPipeError, KeyboardInterrupt):
        pass
