"""Draw the A9 film's still beats at 3840x2160 (Claude, 2026-12-12).

Reuses the A8 pitch film's drawing helpers (pitch/build/make_stills.py: Canvas, code_panel, the title-safe
check). REAL STILL pictures quote repository text through repo_lines / repo_has, which assert the text is
present, so a picture cannot drift from its source. CONSTRUCTED pictures are plain explanatory drawings.

    F:/7270/film-env/Scripts/python.exe youtube/claude-liam-walker-mimic-keep-a9-gamedev/build/make_stills.py
"""
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "pitch" / "build"))
import make_stills as m  # noqa: E402

REEL = Path("F:/7270/reels/claude-liam-walker-mimic-keep-a9-gamedev")
m.REEL = REEL
C, INK, DIM, TERRA, CARD = m.Canvas, m.INK, m.DIM, m.TERRA, m.CARD
SANS, SANSB, SERIFB, MONO = m.SANS, m.SANSB, m.SERIFB, m.MONO
REV = "game source a71661a · film built at 9854ba6 · submitted as tag a9"


def bullets(c, x, y, items, size=72, gap=1.55, fill=INK):
    for it in items:
        c.text((x, y), "•", SANSB(size), fill=TERRA)
        c.text((x + size * 1.1, y), it, SANS(size), fill=fill)
        y += int(size * gap)
    return y


def b00(label):
    c = C("Steering behaviours, taught", "Mimic Keep · CSYE 7270 Assignment 9")
    bullets(c, 260, 520, ["Explain: seek, separation, a limited steering force, decide-then-move",
                          "Show: the scarecrows spreading out in the real game, debug view on",
                          "Try: exercise 1 from the starter — the check fails, the fix, the check passes",
                          "Verdict: what the checks prove, and what one real tryout showed"], size=76)
    c.text((260, 1500), REV, SANS(58), fill=DIM)
    return m.save(c, "B00", label)


def b01(label):
    c = C("Desired − current = steering force", "Explain · Reynolds 1987, 1999")
    ox, oy = 700, 1450
    c.arrow(ox, oy, ox + 900, oy - 80, fill=(70, 150, 220), width=22)
    c.text((ox + 300, oy + 20), "current velocity", SANSB(62), fill=(70, 150, 220))
    c.arrow(ox, oy, ox + 520, oy - 700, fill=TERRA, width=22)
    c.text((ox + 40, oy - 820), "desired velocity (seek + weighted separation)", SANSB(62), fill=TERRA)
    c.arrow(ox + 900, oy - 80, ox + 560, oy - 660, fill=INK, width=18)
    c.text((ox + 980, oy - 500), "steering force, limited to max_force × delta", SANSB(62), fill=INK)
    c.d.ellipse([ox - 40, oy - 40, ox + 40, oy + 40], fill=INK)
    c.text((260, 1620), "Sources: C. W. Reynolds, “Flocks, Herds, and Schools: A Distributed Behavioral Model”, SIGGRAPH 1987;", SANS(50), fill=DIM)
    c.text((260, 1700), "C. W. Reynolds, “Steering Behaviors For Autonomous Characters”, Game Developers Conference 1999.", SANS(50), fill=DIM)
    return m.save(c, "B01", label)


def b02(label):
    c = C("The learner and five objectives", "Explain · Rui's objectives, CHANGE-BRIEF.md §3")
    c.text((260, 470), "A Godot 4 / GDScript programmer who has never written game AI. After the tutorial they can:", SANS(64), fill=DIM)
    bullets(c, 260, 640, ["1  write seek: target − position, capped at max speed",
                          "2  write separation, handle coincident agents, combine it with seek by weight",
                          "3  limit the steering force (per tick) and the final speed",
                          "4  update a group from one snapshot, so node order does not matter",
                          "5  use the checks and the F3 view to find a direction, delta, weight or order mistake"], size=70)
    return m.save(c, "B02", label)


def b06(label):
    c = C("Decide, then move", "Show · godot/game/crowd_steering.gd")
    rel = "godot/game/crowd_steering.gd"
    lines = [m.repo_lines(rel, 29, 29)[0], "    …", *m.repo_lines(rel, 53, 55), "    …", m.repo_lines(rel, 61, 61)[0],
             "    …", m.repo_lines(rel, 73, 73)[0]]
    m.code_panel(c, 240, 470, 3600, [ln.strip("\n") for ln in lines], 0, size=50,
                 title="lines 29, 53–55, 61, 73 (sort → decide from the snapshot → write)")
    c.text((240, 1560), "Reversing the child order changes nothing: R6 measures 0.000000000 px over 600 ticks.", SANS(66))
    return m.save(c, "B06", label)


def b07(label):
    c = C("Every velocity change goes through steer()", "Show · godot/game/steering.gd")
    m.code_panel(c, 240, 470, 3600, m.repo_lines("godot/game/steering.gd", 54, 56), 54, size=42)
    bullets(c, 260, 1060, ["120 px/s² × 1/60 s = 2 px/s per tick; then the speed cap of 45 px/s",
                           "R4 over 69,632 scarecrow-ticks: max Δv 2.0000019 px/s per tick",
                           "First edge rule set v.x = 0: Δv 44.05 px/s in one tick → R4 failed",
                           "Fix (Revision 1): brake in a 44.875 px zone via the desired velocity"], size=62)
    return m.save(c, "B07", label)


def b08(label):
    c = C("Tests and price", "Show · TEST-REPORT.md A9.1–A9.3")
    bullets(c, 260, 480, ["R1–R11: 11 rules, headless, real loop, seeded input — all PASS",
                          "21 earlier test runs: same counts as before A9",
                          "test_pins_a9: 17/0 before; CHANGES rows re-pinned after; 17/0 at 30/60/144",
                          "Price at 41 scarecrows (most alive at once): 7.00–7.79 µs per scarecrow per frame",
                          "Budget 10 µs → worst case ≈ 0.32 ms, 1.9 % of a 16.7 ms frame (CPU only)"], size=70)
    return m.save(c, "B08", label)


def b09(label):
    c = C("Try: run exercise 1's check on the starter", "Try · teach/starter")
    m.code_panel(c, 240, 450, 3600, ["$ GODOT_PROJECT=teach/starter ./scripts/run-test.sh check_ex1_seek.gd 60"], 1, size=54)
    log = "logs/starter_check_ex1_seek_60fps.log"
    first = m.repo_has(log, "FAIL: agent did not move on the first tick; expected movement toward the target (520.0, 280.0). seek may still return Vector2.ZERO.")
    res = m.repo_has(log, "RESULT check_ex1_seek: 2 passed, 3 failed")
    m.code_panel(c, 240, 760, 3600, [first[:78], "    " + first[78:], res], 1, size=50, title=log)
    c.text((240, 1450), "It fails on an assertion, on purpose: seek() in the starter returns Vector2.ZERO.", SANS(66))
    return m.save(c, "B09", label)


def b10(label):
    c = C("The fix, and the check passes", "Try · exercise 1")
    m.code_panel(c, 240, 450, 3600, m.repo_lines("teach/solution/steering.gd", 10, 14), 10, size=56,
                 title="seek() — teach/solution/steering.gd (the learner writes the same idea)")
    log = "evidence/a9-teach-partials/logs/P1_check_ex1_seek.log"
    res = m.repo_has(log, "RESULT check_ex1_seek: 9 passed, 0 failed")
    m.code_panel(c, 240, 1130, 3600, [res], 1, size=56, title=log + " (starter + exercise 1 only)")
    return m.save(c, "B10", label)


def b11(label):
    c = C("Verdict", "What the checks prove — and what they don't")
    bullets(c, 260, 470, ["Prove: code meets each check; each exercise check depends only on its own and earlier exercises",
                          "Do not prove: that a learner understood why",
                          "Tryout (1 classmate, exercise 1): passed 9/0, never stuck,",
                          "    named the cause of both failures before reading the code",
                          "None of the 6 predicted mistakes appeared → still predictions",
                          "Fresh-clone walkthrough: 3 set-up breaks found and fixed in the tutorial"], size=66)
    return m.save(c, "B11", label)


def b12(label):
    c = C("Your turn: the wall challenge", "Your turn · from the repository")
    m.code_panel(c, 240, 450, 3600, ["$ godot --headless --path teach/starter --import",
                                     "$ GODOT_PROJECT=teach/starter ./scripts/run-test.sh check_challenge_wall.gd 60"], 1, size=54)
    bullets(c, 260, 900, ["Finish exercises 1–4 with textbook separation:",
                          "    every exercise check passes, but 3 walkers hang 28 px above the wall",
                          "Goal: every walker lands, at least 35 px beside the agent below it, never moving up",
                          "Hint: press F3 in scenes/wall_scene.tscn and look at the orange push"], size=68)
    return m.save(c, "B12", label)


def b13(label):
    c = C("Who did what", "Close")
    bullets(c, 260, 470, ["Rui: learning objectives, exercise designs, tutorial, in-play checks, walkthrough",
                          "Claude Code: steering, tests, teaching projects, DEBUGGING/REPORT drafts, this film",
                          "Tryout: one classmate of Rui's (anonymous, consent given)",
                          "Next step: a second tryout through exercise 3",
                          "Narration: AI voice (Kokoro am_onyx); captures use scripted input"], size=68)
    c.text((260, 1560), REV, SANS(60), fill=DIM)
    return m.save(c, "B13", label)


def b14(label):
    c = C("Mimic Keep", "Steering behaviours, taught")
    c.text((260, 560), "Rui Sun · walker-mimic-keep-rui-sun", SANS(80), fill=INK)
    m.code_panel(c, 240, 760, 3600, ["teach/TUTORIAL.md      the tutorial (start here)",
                                     "teach/starter/         the project you edit",
                                     "teach/solution/        the answers",
                                     "teach/DEBUGGING.md     failures that really happened",
                                     "teach/REPORT.md        learner, analysis, predicted vs observed"], 1, size=62,
                 title="walker-mimic-keep-rui-sun, tag a9")
    return m.save(c, "B14", label)


DRAW = {"B00": b00, "B01": b01, "B02": b02, "B06": b06, "B07": b07, "B08": b08, "B09": b09, "B10": b10,
        "B11": b11, "B12": b12, "B13": b13, "B14": b14}


def main():
    sheet = json.loads((REEL / "beat_sheet.json").read_text(encoding="utf-8"))
    for b in sheet["beats"]:
        bid = b["beat_id"]
        if bid in DRAW:
            DRAW[bid](b["shot"]["label"])
            b.pop("qc", None)
            print(bid, "drawn")
    (REEL / "beat_sheet.json").write_text(json.dumps(sheet, indent=1, ensure_ascii=False), encoding="utf-8")


if __name__ == "__main__":
    main()
