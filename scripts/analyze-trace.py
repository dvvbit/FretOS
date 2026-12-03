#!/usr/bin/env python3
"""Summarize a FretOS --trace CSV: did every strum on the guitar become a key press, how fast,
and how long each strum key was held."""
import csv, sys

STRUM_BITS = {0x01: "up", 0x02: "down"}
STRUM_KEYS = {126: "up", 125: "down"}                       # Clone Hero default arrows


def stats(xs):
    if not xs:
        return "none"
    s = sorted(xs)
    q = lambda p: s[min(len(s) - 1, int((len(s) - 1) * p))]
    return f"min {s[0]:.1f}  median {q(.5):.1f}  p90 {q(.9):.1f}  p99 {q(.99):.1f}  max {s[-1]:.1f} ms  (n={len(s)})"


rows = list(csv.DictReader(open(sys.argv[1])))
reports = [r for r in rows if r["kind"] == "R"]
keys = [r for r in rows if r["kind"] == "K"]

# --- guitar side
strum_edges, holds, prev, pressed_at = [], [], 0, {}
for r in reports:
    t, b = float(r["t_ms"]), int(r["a"])
    for bit, name in STRUM_BITS.items():
        if b & bit and not prev & bit:
            strum_edges.append((t, name, b)); pressed_at[bit] = t
        if prev & bit and not b & bit and bit in pressed_at:
            holds.append(t - pressed_at[bit])
    prev = b
idle = [float(r["c"]) for r in reports]
waits = [float(r["b"]) for r in reports]

# --- key side
key_downs, key_holds, down_at = [], [], {}
for k in keys:
    t, code, down = float(k["t_ms"]), int(k["a"]), k["b"] == "1"
    if code in STRUM_KEYS:
        if down:
            key_downs.append((t, STRUM_KEYS[code])); down_at[code] = t
        elif code in down_at:
            key_holds.append(t - down_at.pop(code))

# --- match each guitar strum to the key press it caused
lat, missed, j = [], 0, 0
for t, name, _ in strum_edges:
    while j < len(key_downs) and key_downs[j][0] < t - 0.5:
        j += 1
    if j < len(key_downs) and key_downs[j][1] == name and key_downs[j][0] - t < 50:
        lat.append(key_downs[j][0] - t); j += 1
    else:
        missed += 1

print(f"Guitar reports: {len(reports)}")
print(f"  time FretOS spent NOT listening between reads: {stats(idle)}")
print(f"  read wait:                                     {stats(waits)}")
print(f"Strums on the guitar: {len(strum_edges)}   strum key presses sent: {len(key_downs)}")
print(f"  strums that produced NO key press: {missed}")
print(f"  guitar → key press latency: {stats(lat)}")
print(f"  strum switch held on guitar:  {stats(holds)}")
print(f"  strum KEY held (sent to game): {stats(key_holds)}")
for frame in (16.7, 33.3):
    n = sum(h < frame for h in key_holds)
    print(f"  strum key presses shorter than {frame} ms (one frame at {1000/frame:.0f} fps): {n}")
