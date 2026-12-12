"""Build partial learner projects: the starter with the solution's functions for exercises <= k.
usage: python build_partials.py <repo> <outdir>
P1 = seek; P2 = + separation, combine, _later; P3 = + steer; P4only = starter + solution coordinator only.
"""
import re, shutil, sys, pathlib
repo, out = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
sol = (repo / "teach/solution/steering.gd").read_text(encoding="utf-8")
sta = (repo / "teach/starter/steering.gd").read_text(encoding="utf-8")

def blocks(src):
    # split into header + function blocks keyed by name (a block runs to the next top-level line)
    lines = src.splitlines(keepends=True)
    res, cur, name, head = {}, [], None, []
    for ln in lines:
        m = re.match(r"static func (\w+)", ln)
        if m:
            if name: res[name] = "".join(cur)
            name, cur = m.group(1), [ln]
        elif name is None:
            head.append(ln)
        elif ln.strip() == "" or ln.startswith(("\t", " ")) or ln.startswith(("\t\t",)):
            cur.append(ln)
        elif ln.startswith("##"):
            # doc comment of the next function: close the current block
            res[name] = "".join(cur); name = "__doc__" + str(len(res)); cur = [ln]
        else:
            cur.append(ln)
    if name: res[name] = "".join(cur)
    return res

S, T = blocks(sol), blocks(sta)
def make(names):
    src = sta
    for n in names:
        if n in T:
            src = src.replace(T[n], S[n])
        else:
            src = src.rstrip("\n") + "\n\n\n" + S[n]
    return src

plans = {"P1": ["seek"], "P2": ["seek", "separation", "combine", "_later"],
         "P3": ["seek", "separation", "combine", "_later", "steer"], "P4only": []}
for p, names in plans.items():
    d = out / p
    if d.exists(): shutil.rmtree(d)
    shutil.copytree(repo / "teach/starter", d, ignore=shutil.ignore_patterns(".godot"))
    (d / "steering.gd").write_text(make(names), encoding="utf-8", newline="\n")
    if p == "P4only":
        shutil.copy(repo / "teach/solution/coordinator.gd", d / "coordinator.gd")
    print(p, "built with", names or "solution coordinator only")
