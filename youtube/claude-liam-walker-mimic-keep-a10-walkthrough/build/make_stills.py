"""Draw the A10 walkthrough film's still beats at 3840x2160 (Claude, 2026-12-20). Reuses the A8 pitch film's
helpers (pitch/build/make_stills.py); REAL STILL pictures assert their text is in the repository.

    F:/7270/film-env/Scripts/python.exe youtube/claude-liam-walker-mimic-keep-a10-walkthrough/build/make_stills.py
"""
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "pitch" / "build"))
import make_stills as m  # noqa: E402

REEL = Path("F:/7270/reels/claude-liam-walker-mimic-keep-a10-walkthrough")
m.REEL = REEL
C, INK, DIM, TERRA, CARD = m.Canvas, m.INK, m.DIM, m.TERRA, m.CARD
SANS, SANSB, SERIFB, MONO = m.SANS, m.SANSB, m.SERIFB, m.MONO
REV = "game source d356dd0 (frozen) · Godot 4.7.2 · Forward+ · Windows"


def bullets(c, x, y, items, size=70, gap=1.55, fill=INK):
    for it in items:
        c.text((x, y), "•", SANSB(size), fill=TERRA)
        c.text((x + size * 1.1, y), it, SANS(size), fill=fill)
        y += int(size * gap)
    return y


def b00(label):
    c = C("A request, reconstructed", "Walker · the prompt this game grew from")
    c.box(240, 470, 3600, 1300, fill=CARD, outline=INK, width=8, r=40)
    y = 560
    for ln in ["Please use Walker to convert my game design document about",
               "Mimic Keep, a castle-defence game where fire, lightning and ice",
               "arrows each beat a different enemy, into a playable Godot project."]:
        c.text((330, y), ln, SERIFB(96), fill=INK)
        y += 170
    c.text((330, 1150), "Illustrative reconstruction, not a transcript.", SANS(58), fill=DIM)
    c.text((240, 1500), REV, SANS(58), fill=DIM)
    return m.save(c, "B00", label)


def b01(label):
    c = C("What exists now", "Summary · README.md, Assignment 10 final build")
    m.repo_has("README.md", "State claimed: export-ready on this machine")
    bullets(c, 260, 480, ["A title screen and menus, all by keyboard",
                          "Encounter 1 \"the fast enemy\" and Encounter 2 \"who first\", 90 s each",
                          "Endless: cards from XP and boss kills, a boss every 2:30",
                          "A save file; a Windows export",
                          "Captures: Rui's hand play; one scripted steering view, labelled"], size=74)
    c.text((260, 1500), REV, SANS(58), fill=DIM)
    return m.save(c, "B01", label)


def b11(label):
    c = C("Verdict", "TEST-REPORT.md · PERFORMANCE.md")
    m.repo_has("PERFORMANCE.md", "11.01 / 10.87 / 11.16")
    bullets(c, 260, 470, ["Observed in Rui's play: front door, both encounters (with mistakes),",
                          "    cards, two bosses, a failure at 5:35, records surviving a restart",
                          "Measured, over budget: steering 10.87-11.16 µs per enemy (dense 41; budget 10)",
                          "Simulated, not people: the Endless balance numbers (a bot)",
                          "Untested: whether anyone but Rui finds it fun; a new player's tactics"], size=66)
    return m.save(c, "B11", label)


def b12(label):
    c = C("Your turn", "A suggested Walker prompt")
    c.box(240, 470, 3600, 1250, fill=CARD, outline=INK, width=8, r=40)
    y = 560
    for ln in ["When a frozen slime is nearer, make the archer prefer the slime that",
               "is still running. Keep every existing check green, and say what one",
               "playtest of Encounter 1 should show if the change is right."]:
        c.text((330, y), ln, SERIFB(84), fill=INK)
        y += 150
    m.repo_has("evidence/a10-audit/AUDIT.md", "48 of 759 shots (6.3 %)")
    c.text((330, 1080), "From the audit: 48 of 759 ice shots went to an already frozen slime (6.3 %).", SANS(58), fill=DIM)
    return m.save(c, "B12", label)


def b13(label):
    c = C("Who did what", "Close · SOURCES.md")
    bullets(c, 260, 470, ["Rui: the design, every design call, every playtest",
                          "Claude Code: code, tests, simulations, the steering capture, this edit",
                          "OpenAI Codex: the final balance direction and the new art",
                          "Captures: Rui's hand play, one scripted steering view",
                          "Narration: AI voice (Kokoro am_onyx)"], size=84)
    c.text((260, 1560), REV, SANS(66), fill=DIM)
    return m.save(c, "B13", label)


DRAW = {"B00": b00, "B01": b01, "B11": b11, "B12": b12, "B13": b13}


def main():
    sheet = json.loads((REEL / "beat_sheet.json").read_text(encoding="utf-8"))
    for b in sheet["beats"]:
        if b["beat_id"] in DRAW:
            print(b["beat_id"], "drawn", DRAW[b["beat_id"]](b["shot"]["label"]))
    (REEL / "beat_sheet.json").write_text(json.dumps(sheet, indent=1, ensure_ascii=False), encoding="utf-8")


if __name__ == "__main__":
    main()
