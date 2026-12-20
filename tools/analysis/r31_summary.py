"""A10 Revision 31: summarise the ROW lines of tools/balance_r31.gd runs (evidence/a10-rev31/sim*/*.txt).

    python tools/analysis/r31_summary.py evidence/a10-rev31/sim [route ...]

Per route and for all routes together: starts, median survival, first-boss kills / starts, second-boss encounters /
starts, second-boss kills / encounters, third and fourth encounters / starts, fourth kills / starts, natural full-pool
runs (47 cards) and their survival after the pool was full. A boss counts as encountered when it spawned.
"""
import json
import pathlib
import statistics
import sys


def load(folder, routes=None):
    rows = []
    for p in sorted(pathlib.Path(folder).glob("*.txt")):
        for line in p.read_text(encoding="utf-8", errors="replace").splitlines():
            if line.startswith("ROW "):
                r = json.loads(line[4:])
                if routes is None or r["route"] in routes:
                    rows.append(r)
    return rows


def clock(s):
    return "%d:%04.1f" % (int(s // 60), s - 60 * int(s // 60))


def stats(rows):
    n = len(rows)
    if n == 0:
        return None
    ends = [r["end"] for r in rows]

    def met(k):
        return sum(1 for r in rows if len(r["bosses"]) >= k)

    def killed(k):
        return sum(1 for r in rows if len(r["bosses"]) >= k and r["bosses"][k - 1]["killed"] >= 0)

    full = [r for r in rows if r["full"] >= 0]
    after = [r["end"] - r["full"] for r in full]
    return {
        "starts": n,
        "median_s": statistics.median(ends),
        "b1_kill": (killed(1), n),
        "b2_seen": (met(2), n),
        "b2_kill_of_seen": (killed(2), met(2)),
        "b3_seen": (met(3), n),
        "b4_seen": (met(4), n),
        "b4_kill": (killed(4), n),
        "capped": sum(1 for r in rows if r["capped"]),
        "full_runs": len(full),
        "after_full_median_s": statistics.median(after) if after else None,
        "median_cards": statistics.median([r["cards"] for r in rows]),
    }


def frac(t):
    a, b = t
    return "%d/%d (%.2f%%)" % (a, b, 100.0 * a / b) if b else "%d/0" % a


def show(name, s):
    if s is None:
        print("%-12s no rows" % name)
        return
    print("%-12s starts %3d | median %s (%.1f s) | B1 kill %s | B2 seen %s | B2 kill/seen %s | B3 seen %s | B4 seen %s | B4 kill %s | full %d (after full median %s) | capped %d | median cards %s" % (
        name, s["starts"], clock(s["median_s"]), s["median_s"], frac(s["b1_kill"]), frac(s["b2_seen"]),
        frac(s["b2_kill_of_seen"]), frac(s["b3_seen"]), frac(s["b4_seen"]), frac(s["b4_kill"]), s["full_runs"],
        "-" if s["after_full_median_s"] is None else "%.1f s" % s["after_full_median_s"], s["capped"], s["median_cards"]))


def main():
    folder = sys.argv[1]
    routes = sys.argv[2:] or None
    rows = load(folder, routes)
    names = sorted({r["route"] for r in rows})
    for name in names:
        show(name, stats([r for r in rows if r["route"] == name]))
    show("ALL", stats(rows))


if __name__ == "__main__":
    main()
