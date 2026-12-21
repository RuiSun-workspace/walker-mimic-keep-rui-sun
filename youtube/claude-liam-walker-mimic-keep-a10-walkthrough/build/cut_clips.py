"""Cut an A10 film's capture beats from the takes, burn their labels, set their durations (Claude, 2026-12-20;
adapted from the A9 film's cut_clips.py).

Timing contract (as A7-A9): each capture beat is ONE contiguous interval of one take at normal speed, never retimed or
spliced; its length is the narration plus a 0.4 s tail, in whole frames. The takes are SCRIPTED-INPUT captures of the
frozen game source d356dd0 (build/capture_a10_film.gd), Movie Maker 1280x720 at 30 fps, scaled 3x (nearest) to 4K.
Movie Maker's game audio is not used; each beat's audio is its narration, padded to the clip.

    F:/7270/film-env/Scripts/python.exe <film>/build/cut_clips.py <gdd|walkthrough>
"""
import hashlib
import json
import math
import subprocess
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

FF = "F:/7270/tools/ffmpeg-9.0.1-essentials_build/bin/"
FPS, TAIL = 30, 0.4
CAPS = Path("F:/7270/a10-captures")
TAKE_FILE = {"front": CAPS / "avi-front/take.avi", "enc2": CAPS / "avi-enc2/take.avi", "endless": CAPS / "avi-endless/take.avi",
             "relaunch": CAPS / "avi-relaunch/take.avi", "crowd": CAPS / "avi-crowd/take.avi", "fail": CAPS / "fail/f%08d.png",
             "hand1": CAPS / "hand/take1.avi", "hand2": CAPS / "hand/take2.avi"}
HAND = {"hand1", "hand2"}   # Rui's hand play (record_hand.ps1 / record_relaunch.ps1), 2026-12-20 evening
# beat -> (take, first frame); frame numbers come from the takes' printed notes (capture-*.log, avi-*.out).
WINDOWS = {
    # Hand-play cut (Claude, 2026-12-20 21:xx): ("take", first) or ("take", None, last) when the beat must END on a moment
    # (the gate reaching 79, the title showing the record, the end screen and title). Frames found from contact sheets.
    "walkthrough": {"B02": ("hand1", 0), "B03": ("hand1", None, 2185), "B04": ("hand1", None, 3480), "B05": ("hand1", 5430),
                    "B06": ("hand1", 7740), "B07": ("crowd", 3790), "B08": ("hand1", 18050), "B09": ("hand1", None, 19660),
                    "B10": ("hand2", 0)},
    # the scripted first cut: B02 front 0, B03 front 1035, B04 front 2792, B05 enc2 955, B06 endless 2080, B07 crowd 3790,
    # B08 endless 5140, B09 fail 1640, B10 relaunch 0 (film SHA 7b485b9b..., superseded)
    "gdd": {"B04": ("enc2", 955), "B07": ("crowd", 3380)},
}
SUB = "scripted input (capture_a10_film.gd) · Movie Maker 1280×720, 3× · take {take} {t0}–{t1}"
SUB_HAND = "Rui's keyboard and mouse · Movie Maker 1280×720, 3×, capture copy paced to real time · take {take} {t0}–{t1}"
LABEL_BOX = {}


def sh(*args):
    subprocess.run([str(a) for a in args], check=True)


def sha(p):
    return hashlib.sha256(Path(p).read_bytes()).hexdigest()


def mmss(frame):
    s = frame / FPS
    return f"{int(s // 60)}:{s % 60:04.1f}"


def frames_in(take):
    p = TAKE_FILE[take]
    if "%" in str(p):
        return len(list(p.parent.glob("f*.png")))
    out = subprocess.run([FF + "ffprobe.exe", "-v", "error", "-count_packets", "-select_streams", "v:0", "-show_entries",
                          "stream=nb_read_packets", "-of", "csv=p=0", str(p)], capture_output=True, text=True).stdout
    return int(out.strip())


def label_png(reel, bid, main, sub):
    font = ImageFont.truetype("C:/Windows/Fonts/segoeuib.ttf", 64)
    small = ImageFont.truetype("C:/Windows/Fonts/segoeui.ttf", 42)
    img = Image.new("RGBA", (3840, 2160), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    w = max(d.textlength(main, font=font), d.textlength(sub, font=small))
    x0, bw, bh = 240, int(w) + 96, 196
    y0 = 2012 - bh
    d.rectangle([x0, y0, x0 + bw, y0 + bh], fill=(12, 12, 18, 235))
    d.text((x0 + 48, y0 + 22), main, font=font, fill=(244, 241, 232, 255))
    d.text((x0 + 48, y0 + 116), sub, font=small, fill=(205, 210, 224, 255))
    p = reel / "assets" / f"label-{bid}.png"
    p.parent.mkdir(parents=True, exist_ok=True)
    img.save(p)
    LABEL_BOX[bid] = [round(x0 / 3840, 3), round(y0 / 2160, 3), round((x0 + bw) / 3840, 3), round((y0 + bh) / 2160, 3)]
    return p


def main():
    film = sys.argv[1]
    reel = Path(f"F:/7270/reels/claude-liam-walker-mimic-keep-a10-{film}")
    sheet = json.loads((reel / "beat_sheet.json").read_text(encoding="utf-8"))
    beats = {b["beat_id"]: b for b in sheet["beats"]}
    timings = json.loads((reel / "mp3" / "timings.json").read_text())
    windows = {}
    for bid, win in WINDOWS[film].items():
        take, start = win[0], win[1]
        total = frames_in(take)
        n = math.ceil((float(timings[bid]) + TAIL) * FPS - 1e-9)
        if start is None:
            start = win[2] - n
        assert start >= 0, (bid, start)
        assert start + n <= total, (bid, take, start, n, total)
        b = beats[bid]
        sub = (SUB_HAND if take in HAND else SUB).format(take=take, t0=mmss(start), t1=mmss(start + n))
        media = reel / "media" / f"{bid}.mp4"
        media.parent.mkdir(exist_ok=True)
        src = TAKE_FILE[take]
        if "%" in str(src):
            inp = ["-framerate", FPS, "-start_number", start, "-i", src]
        else:
            inp = ["-ss", f"{start / FPS:.6f}", "-i", src]
        sh(FF + "ffmpeg.exe", "-y", "-v", "error", *inp, "-i", label_png(reel, bid, b["shot"]["label"], sub),
           "-filter_complex", "[0:v]scale=3840:2160:flags=neighbor[c];[c][1:v]overlay=0:0", "-frames:v", n,
           "-c:v", "libx264", "-preset", "medium", "-crf", 16, "-pix_fmt", "yuv420p", "-r", FPS, "-an", media)
        dur = n / FPS
        (reel / "mix").mkdir(exist_ok=True)
        audio = reel / "mix" / f"{bid}.wav"
        sh(FF + "ffmpeg.exe", "-y", "-v", "error", "-i", reel / "mp3" / f"beat-{bid}.mp3",
           "-af", "aresample=48000,aformat=channel_layouts=stereo,apad", "-t", f"{dur:.6f}",
           "-ar", 48000, "-ac", 2, "-c:a", "pcm_s16le", audio)
        b["audio_file"] = audio.relative_to(reel).as_posix()
        b["actual_duration_s"] = round(dur, 4)
        b["render_duration_s"] = dur
        b["shot"]["clip_file"] = f"media/{bid}.mp4"
        b["shot"]["label_sub"] = sub
        b["shot"]["capture_window"] = {"take": take, "frames": [start, start + n], "start_s": round(start / FPS, 4),
                                       "end_s": round((start + n) / FPS, 4), "media_sha256": sha(media)}
        b.setdefault("qc", {})["full_bleed"] = True
        b["qc"]["full_bleed_reason"] = "Engine capture scaled to 3840x2160 fills the frame by design."
        b["qc"]["contrast_regions"] = [{"label": "burned-in shot label", "box": LABEL_BOX[bid]}]
        b["qc"]["contrast_reason"] = ("Engine footage of a green meadow and the game's own HUD by design; the text a viewer must "
                                      "read is the burned-in label, so contrast is measured there.")
        windows[bid] = b["shot"]["capture_window"]
        print(bid, take, f"frames {start}-{start + n}", f"{dur:.2f}s")
    (reel / "beat_sheet.json").write_text(json.dumps(sheet, indent=1, ensure_ascii=False), encoding="utf-8")
    (reel / "capture").mkdir(exist_ok=True)
    (reel / "capture" / "windows.json").write_text(json.dumps(windows, indent=1), encoding="utf-8")


if __name__ == "__main__":
    main()
