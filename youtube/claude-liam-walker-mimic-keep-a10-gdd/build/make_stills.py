"""Draw the A10 GDD film's still beats at 3840x2160 (Claude, 2026-12-20).

Reuses the A8 pitch film's helpers (pitch/build/make_stills.py). REAL STILL pictures quote repository text through
repo_has, which asserts the text is present, so a picture cannot drift from its source. CONSTRUCTED pictures are
plain drawings or a reconstructed prompt, and say so in their label.

    F:/7270/film-env/Scripts/python.exe youtube/claude-liam-walker-mimic-keep-a10-gdd/build/make_stills.py
"""
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "pitch" / "build"))
import make_stills as m  # noqa: E402

REEL = Path("F:/7270/reels/claude-liam-walker-mimic-keep-a10-gdd")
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


def table(c, x0, y0, cols, rows, widths, size=60, rh=120, head_fill=CARD):
    x = x0
    for i, h in enumerate(cols):
        c.d.rectangle([x, y0, x + widths[i], y0 + rh], fill=head_fill, outline=INK, width=4)
        c.text((x + 30, y0 + 28), h, SANSB(size), fill=INK)
        x += widths[i]
    y = y0 + rh
    for r in rows:
        x = x0
        for i, v in enumerate(r):
            c.d.rectangle([x, y, x + widths[i], y + rh], fill=m.BG, outline=INK, width=4)
            c.text((x + 30, y + 28), v, SANS(size), fill=INK)
            x += widths[i]
        y += rh
    return y


def b00(label):
    c = C("A request, reconstructed", "Walker · the prompt this project grew from")
    c.box(240, 470, 3600, 1300, fill=CARD, outline=INK, width=8, r=40)
    lines = ["Please use Walker to convert my game design document about",
             "Mimic Keep, a castle-defence game where fire, lightning and ice",
             "arrows each beat a different enemy, into a playable Godot project."]
    y = 560
    for ln in lines:
        c.text((330, y), ln, SERIFB(96), fill=INK)
        y += 170
    c.text((330, 1150), "Illustrative reconstruction, not a transcript. The real design: 33 dated revisions in CHANGE-BRIEF.md.", SANS(58), fill=DIM)
    c.text((240, 1500), REV, SANS(58), fill=DIM)
    return m.save(c, "B00", label)


def b01(label):
    c = C("What was built", "Summary · README.md, Assignment 10 final build")
    m.repo_has("README.md", "The two teaching levels were never built")
    bullets(c, 260, 480, ["Two 90-second encounters: \"the fast enemy\" and \"who first\"",
                          "Endless, the main mode: 17 cards (47 levels), a boss every 2:30",
                          "A save file, a keyboard front door, a Windows export",
                          "Not built: the two teaching levels (deferred, hidden on the title)"], size=76)
    c.text((260, 1450), "Next: the design document, rule by rule, with what proves each one.", SANS(66), fill=DIM)
    return m.save(c, "B01", label)


def b02(label):
    c = C("One status per feature", "GDD.md §14 (48 features) and §5 (goals)")
    table(c, 260, 470, ["Status", "Features", "Meaning"],
          [["tested", "27", "a check reads the rule"],
           ["implemented", "14", "the code exists; no check reads it"],
           ["proposed", "7", "designed, not built"]],
          [700, 520, 2100], size=68, rh=150)
    c.text((260, 1250), "Goals: 16 stay human decision pending: fun, fair, readable — no test can say.", SANSB(66), fill=TERRA)
    return m.save(c, "B02", label)


def b03(label):
    c = C("Each element has its own range of advantage", "Pillar · tuning.gd, pinned by test_enemy_table.gd")
    m.repo_has("godot/game/tuning.gd", "const IRON_CONDUCTION := 20.0")
    m.repo_has("godot/game/tuning.gd", "const IGNITE_DAMAGE := 6.0")
    table(c, 240, 460, ["No cards", "Straw", "Wooden shield", "Iron", "Water slime"],
          [["Fire", "10 + 6 ignite, burns 4/s", "chip 5; burns it 8/s", "2", "10, never burns"],
           ["Lightning", "10", "chip 5", "2 + 20 conducts", "10 + 10 conducts"],
           ["Ice", "10, half speed 3 s", "chip 5, puts fire out", "2, half speed", "10, frozen 3 s"]],
          [520, 780, 720, 660, 700], size=50, rh=150)
    c.text((240, 1250), "Fire on a chilled enemy: +15 (Melt raises it). Iron's armour: physical damage x 0.2.", SANS(60), fill=DIM)
    return m.save(c, "B03", label)


def b05(label):
    c = C("Endless: a bot's numbers, a human's verdict", "Revision 31 · evidence/a10-rev31/summary-main.txt")
    m.repo_has("evidence/a10-rev31/summary-main.txt", "B4 kill 15/240 (6.25%)")
    m.repo_has("evidence/a10-rev31/summary-main.txt", "B1 kill 237/240 (98.75%)")
    table(c, 240, 450, ["240 simulated starts", "Result"],
          [["median survival", "6:47.5"], ["first boss killed", "237 / 240"], ["second boss killed after meeting it", "164 / 234"],
           ["fourth boss killed", "15 / 240 (6 %)"], ["Multishot first vs last", "44/59 vs 25/55 (29 points)"]],
          [1700, 1500], size=58, rh=130)
    m.repo_has("FRICTIONAL.md", "终于到达了一个较为平衡的一个版本")
    c.text((240, 1330), "Rui (one player): \"the three card builds finally reached a fairly balanced version\"", SANSB(62), fill=TERRA)
    return m.save(c, "B05", label)


def b06(label):
    c = C("The pitch ledger", "GDD.md Appendix C · 5 delivered · 6 changed · 0 dropped")
    m.repo_has("GDD.md", "## Appendix C. Pitch ledger")
    table(c, 240, 440, ["Assignment 8 promise", "Verdict"],
          [["Ice and lightning", "delivered"], ["Level-up cards", "delivered"], ["Title and end screens", "delivered"],
           ["Endless mode", "delivered"], ["The pinned damage-table test", "delivered"], ["The two reactions", "changed"],
           ["Two more enemy types", "changed: three, plus bosses"], ["Extended balance simulation", "changed"],
           ["A tuning log", "changed: dated revisions"], ["A Windows export a stranger can download", "changed: built, not published"],
           ["Out: \"no save system\"", "changed: built (course required)"]],
          [2100, 1250], size=46, rh=112)
    return m.save(c, "B06", label)


def b08(label):
    c = C("Save rules, written before the code", "CHANGE-BRIEF.md §7 · test_save_file, test_save_game")
    bullets(c, 260, 470, ["Read the version first; never overwrite a newer file",
                          "Check the whole file before live state changes",
                          "Warn and stay playable on any failure",
                          "Write save.json.tmp, then rename it over save.json",
                          "Tests: round trip, missing, corrupt, newer, unwritable",
                          "No test touches the real save: folder hashed before and after"], size=70)
    m.repo_has("prompts/a10/rui-playtest-notes.md", "重开后记录还在")
    c.text((260, 1520), "Rui, after quitting and relaunching: \"the records are still there\" (his words, translated)", SANS(62), fill=DIM)
    return m.save(c, "B08", label)


def b09(label):
    c = C("Export state: export-ready, on this machine", "evidence/a10-final-export/NOTES.md")
    m.repo_has("evidence/a10-final-export/NOTES.md", "306 files")
    m.repo_has("evidence/a10-final-export/windows-sha256.txt", "d34d36f3be1a6c49c56525ae86469b92e4f417ddf0b43cf00dd80c385c4b0562")
    bullets(c, 260, 470, ["Windows Desktop x64 · Forward+ · no renderer switch",
                          "Preset excludes tests/, tools/, previews/, audit/; no credentials",
                          "Pack: 306 files, nothing that should not ship",
                          "Release with 4.7.2 templates; launched headless and windowed",
                          "Rui played it: \"almost no difference from the original\"",
                          "Not shown: that it runs on another machine"], size=70)
    c.text((260, 1560), "MimicKeep.exe  d34d36f3…0562   MimicKeep.pck  3d859a7b…51bf4", MONO(52), fill=DIM)
    return m.save(c, "B09", label)


def b10(label):
    c = C("Verdict: the five capacities", "Rui's choices · FRICTIONAL.md, SOURCES.md")
    table(c, 240, 440, ["", "Moment", "Cited"],
          [["PA", "6-minute simulation vs a 17-minute run: bot and numbers rebuilt", "1295b8f, 3109791"],
           ["PF", "4 enemies vs 3 elements; a right-vs-wrong standard first", "f54e58a, Revision 4"],
           ["TO", "runs 1-8: plan, approve, build, gate, HANDOFF", "439a670 … b326c63"],
           ["IJ", "Encounter 2 rewards only the right element and order", "Revisions 21, 22, 32"],
           ["EI", "every Endless change re-checked on both encounters", "test_encounter_bots"]],
          [200, 2350, 800], size=52, rh=150)
    c.text((240, 1440), "Not shown by any check: fun for others; a new player's tactics (no tryout yet).", SANS(60), fill=DIM)
    return m.save(c, "B10", label)


def b11(label):
    c = C("Your turn", "A suggested Walker prompt")
    c.box(240, 470, 3600, 1250, fill=CARD, outline=INK, width=8, r=40)
    lines = ["Revise Encounter 2 so that a new player, told only the enemy facts,",
             "changes tactics on the second try. Keep the who-first gap measurable,",
             "and say how one tryout with one new player would show it."]
    y = 560
    for ln in lines:
        c.text((330, y), ln, SERIFB(84), fill=INK)
        y += 150
    c.text((330, 1080), "One hypothesis, one test a person can fail.", SANS(60), fill=DIM)
    return m.save(c, "B11", label)


def b12(label):
    c = C("Who did what", "Close · SOURCES.md, labour-separation disclosure")
    bullets(c, 260, 470, ["Rui: the design, every design call, every playtest, the acceptance",
                          "Claude Code: code, tests, simulations, gates, the documents' facts",
                          "OpenAI Codex: the final balance direction (R26-R31) and the new art",
                          "Narration: AI voice (Kokoro am_onyx); captures use scripted input"], size=70)
    c.text((260, 1450), REV, SANS(60), fill=DIM)
    return m.save(c, "B12", label)


DRAW = {"B00": b00, "B01": b01, "B02": b02, "B03": b03, "B05": b05, "B06": b06, "B08": b08, "B09": b09,
        "B10": b10, "B11": b11, "B12": b12}


def main():
    sheet = json.loads((REEL / "beat_sheet.json").read_text(encoding="utf-8"))
    for b in sheet["beats"]:
        bid = b["beat_id"]
        if bid in DRAW:
            box = DRAW[bid](b["shot"]["label"])
            b.setdefault("qc", {})
            print(bid, "drawn", box)
    (REEL / "beat_sheet.json").write_text(json.dumps(sheet, indent=1, ensure_ascii=False), encoding="utf-8")


if __name__ == "__main__":
    main()
