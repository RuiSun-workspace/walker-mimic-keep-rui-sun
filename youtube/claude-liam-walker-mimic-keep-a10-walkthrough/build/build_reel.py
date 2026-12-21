"""Turn the A10 walkthrough film beat sheet (youtube/claude-liam-walker-mimic-keep-a10-walkthrough/beat_sheet.json) into the toolkit's beat sheet (Claude, 2026-11-24).

Source of truth: pitch/beat_sheet.json (narration approved by Rui, 2026-11-24). This script only adds the fields
the local Brutalist toolkit (F:/7270/brutalist.art @ 29ba0e8) needs to voice and compile it; it never changes a
word of narration. Every non-capture beat becomes a picture made by make_stills.py (media/<beat>.png); every
capture beat is cut from the take by cut_clips.py (media/<beat>.mp4).

    F:/7270/film-env/Scripts/python.exe pitch/build/build_reel.py   ->  REEL/beat_sheet.json
"""
import json
from pathlib import Path

HERE = Path(__file__).resolve().parent
PITCH = HERE.parent   # the film folder (named PITCH for history)
REEL = Path("F:/7270/reels/claude-liam-walker-mimic-keep-a10-walkthrough")


def main():
    src = json.loads((PITCH / "beat_sheet.json").read_text(encoding="utf-8"))
    md = src["metadata"]
    beats = []
    for b in src["beats"]:
        shot = dict(b["shot"])
        out = {"beat_id": b["beat_id"], "act": b["act"], "narration_text": b["narration_text"],
               "voice": md["voice"], "engine": md["engine"], "estimated_duration_s": b["estimated_duration_s"]}
        if "tail_silence_s" in b:
            out["tail_silence_s"] = b["tail_silence_s"]
        if shot["type"] == "CAPTURE":
            shot["source"] = "screen"
        elif shot["type"] == "GRAPHIC":
            pass                             # the outro, rendered separately (render_outro.ps1)
        else:
            shot["motion"] = "hold"          # no Ken Burns drift over text
            out["image_file"] = f"assets/{b['beat_id'].lower()}.png"
        out["shot"] = shot
        beats.append(out)
    sheet = {"metadata": {
        "title": md["title"], "slug": md["slug"], "kind": "godot-walkthrough", "author": md["author"],
        "audience": md["audience"], "engine": md["engine"], "voice": md["voice"], "voice_kokoro": md["voice"],
        "voice_note": md["voice_note"], "palette": "claude", "ground": "#FAF9F5", "aspect_ratio": "16:9",
        "fit": "crop", "captions": False, "game": md["game"], "captures": md["captures"],
        "label_rule": md["label_rule"], "structure": md["structure"],
        "note": "A10 godot-walkthrough film (walker) for walker-mimic-keep-rui-sun, built by Claude with Rui full authority over the narration (2026-12-20). "
                "Local tools only; no paid service."},
        "beats": beats}
    timings = REEL / "mp3" / "timings.json"     # re-runs keep the measured narration (generate_audio_kokoro.py)
    if timings.is_file():
        t = json.loads(timings.read_text())
        for b in beats:
            if b["beat_id"] in t:
                b["audio_file"] = f"mp3/beat-{b['beat_id']}.mp3"
                b["actual_duration_s"] = float(t[b["beat_id"]])
    # The regular outro (OUTRO-LOCK): ClaudeTitleOutro rendered by remotion_scenes.py, with the stock @NikBearBrown jingle
    # picked by sha256(slug) mod 6 + 1 (the toolkit has no picker code; the A2/A7 rule), at -8 dB, card length = jingle.
    import hashlib, subprocess
    jn = int(hashlib.sha256(md["slug"].encode()).hexdigest(), 16) % 6 + 1
    jw = REEL / "mix" / "B14-jingle.wav"
    if jw.is_file():
        dur = float(subprocess.run(["F:/7270/tools/ffmpeg-9.0.1-essentials_build/bin/ffprobe.exe", "-v", "error", "-show_entries",
                                    "format=duration", "-of", "csv=p=0", str(jw)], capture_output=True, text=True).stdout)
        for b in beats:
            if b["beat_id"] == "B14":
                b["audio_file"] = "mix/B14-jingle.wav"
                b["actual_duration_s"] = dur
                b["estimated_duration_s"] = dur
                b["jingle"] = {"source": f"brutalist.art logos/bear-brown/bear-brown-{jn}.mp3 (stock @NikBearBrown jingle, unchanged except gain)",
                               "pick": f"sha256(slug) mod 6 + 1 = {jn}", "gain_db": -8}
                b["shot"] = {"type": "GRAPHIC", "source": "remotion", "motion": "reveal", "label": "regular outro",
                             "remotion": {"pattern": "ClaudeTitleOutro", "props": {"title": md["title"], "slug": md["slug"],
                                                                                    "durationSeconds": dur}}}
    REEL.mkdir(parents=True, exist_ok=True)
    (REEL / "beat_sheet.json").write_text(json.dumps(sheet, indent=1, ensure_ascii=False), encoding="utf-8")
    print(len(beats), "beats,", sum(len(b["narration_text"].split()) for b in beats), "words ->", REEL / "beat_sheet.json")


if __name__ == "__main__":
    main()
