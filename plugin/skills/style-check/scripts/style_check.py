#!/usr/bin/env python3
"""Style check for a finished vertical short.

Checks a rendered video (and optionally its captions .srt) against simple,
measurable rules from the style guide, and prints PASS / WARN / FAIL lines.

Usage:
    python style_check.py short.mp4 [--srt captions.srt] [--rules rules.json] [--json]

Needs ffmpeg and ffprobe on PATH. Uses only the Python standard library.
Exit code: 0 when nothing failed, 1 when any rule failed, 2 on a usage error.
"""
from __future__ import annotations

import argparse
import json
import re
import shutil
import subprocess
import sys
from dataclasses import asdict, dataclass
from pathlib import Path

DEFAULT_RULES = {
    "width": 1080,
    "height": 1920,
    "min_fps": 24,
    "max_duration_s": 180,          # YouTube Shorts limit
    "target_duration_s": [25, 60],  # sweet spot for explainer shorts
    "target_lufs": -14.0,
    "lufs_tolerance": 2.0,
    "max_true_peak_db": -1.0,
    "max_avg_shot_s": 3.5,          # explainer shorts cut fast
    "scene_threshold": 0.3,
    "hook_caption_by_s": 1.0,       # first words on screen within 1 second
    "max_caption_chars": 32,
    "max_words_per_second": 3.6,
}


@dataclass
class Result:
    rule: str
    status: str  # PASS, WARN, FAIL
    detail: str


def _run(cmd: list[str]) -> subprocess.CompletedProcess:
    return subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace")


def probe(video: Path) -> dict:
    out = _run([
        "ffprobe", "-v", "error", "-print_format", "json",
        "-show_streams", "-show_format", str(video),
    ])
    if out.returncode != 0:
        raise RuntimeError(f"ffprobe could not read {video}: {out.stderr.strip()}")
    return json.loads(out.stdout)


def _fps(rate: str) -> float:
    try:
        num, den = rate.split("/")
        return float(num) / float(den) if float(den) else 0.0
    except (ValueError, ZeroDivisionError):
        return 0.0


def loudness(video: Path) -> tuple[float | None, float | None]:
    """Integrated loudness (LUFS) and true peak (dBTP) using ffmpeg's ebur128 filter."""
    out = _run(["ffmpeg", "-hide_banner", "-nostats", "-i", str(video),
                "-filter_complex", "ebur128=peak=true", "-f", "null", "-"])
    text = out.stderr
    summary = text[text.rfind("Summary:"):] if "Summary:" in text else text
    i = re.search(r"I:\s*(-?[\d.]+|-inf)\s*LUFS", summary)
    p = re.search(r"Peak:\s*(-?[\d.]+|-inf)\s*dBFS", summary)
    lufs = float(i.group(1)) if i and i.group(1) != "-inf" else None
    peak = float(p.group(1)) if p and p.group(1) != "-inf" else None
    return lufs, peak


def scene_cuts(video: Path, threshold: float) -> list[float]:
    """Times (seconds) where the picture changes sharply, i.e. likely cuts."""
    out = _run(["ffmpeg", "-hide_banner", "-nostats", "-i", str(video),
                "-vf", f"select='gt(scene,{threshold})',showinfo", "-an", "-f", "null", "-"])
    return [float(t) for t in re.findall(r"pts_time:([\d.]+)", out.stderr)]


_TS = re.compile(r"(\d+):(\d+):(\d+)[,.](\d+)\s*-->\s*(\d+):(\d+):(\d+)[,.](\d+)")


def parse_srt(path: Path) -> list[tuple[float, float, str]]:
    blocks = re.split(r"\r?\n\s*\r?\n", path.read_text(encoding="utf-8-sig").strip())
    cues = []
    for block in blocks:
        lines = [l for l in block.splitlines() if l.strip()]
        for idx, line in enumerate(lines):
            m = _TS.search(line)
            if m:
                g = [int(x) for x in m.groups()]
                start = g[0] * 3600 + g[1] * 60 + g[2] + g[3] / 1000
                end = g[4] * 3600 + g[5] * 60 + g[6] + g[7] / 1000
                cues.append((start, end, " ".join(lines[idx + 1:]).strip()))
                break
    return cues


def check(video: Path, srt: Path | None, rules: dict) -> list[Result]:
    r: list[Result] = []
    info = probe(video)
    v = next((s for s in info["streams"] if s.get("codec_type") == "video"), None)
    a = next((s for s in info["streams"] if s.get("codec_type") == "audio"), None)
    duration = float(info["format"].get("duration", 0))

    if v is None:
        return [Result("video stream", "FAIL", "no video stream found")]

    w, h = int(v["width"]), int(v["height"])
    ok = (w, h) == (rules["width"], rules["height"])
    r.append(Result("resolution", "PASS" if ok else "FAIL", f"{w}x{h} (want {rules['width']}x{rules['height']})"))

    fps = _fps(v.get("avg_frame_rate") or v.get("r_frame_rate", "0/1"))
    r.append(Result("frame rate", "PASS" if fps >= rules["min_fps"] else "FAIL", f"{fps:.2f} fps (min {rules['min_fps']})"))

    lo, hi = rules["target_duration_s"]
    if duration > rules["max_duration_s"]:
        r.append(Result("length", "FAIL", f"{duration:.1f}s is over the {rules['max_duration_s']}s Shorts limit"))
    elif lo <= duration <= hi:
        r.append(Result("length", "PASS", f"{duration:.1f}s"))
    else:
        r.append(Result("length", "WARN", f"{duration:.1f}s (explainers usually land between {lo} and {hi}s)"))

    r.append(Result("codec", "PASS" if v.get("codec_name") == "h264" else "WARN",
                    f"{v.get('codec_name')} (H.264 uploads most reliably)"))

    if a is None:
        r.append(Result("audio", "FAIL", "no audio track (voice-over and SFX are part of the style)"))
    else:
        lufs, peak = loudness(video)
        if lufs is None:
            r.append(Result("loudness", "FAIL", "audio is silent"))
        else:
            off = abs(lufs - rules["target_lufs"])
            r.append(Result("loudness", "PASS" if off <= rules["lufs_tolerance"] else "WARN",
                            f"{lufs:.1f} LUFS (target {rules['target_lufs']} +/- {rules['lufs_tolerance']})"))
        if peak is not None:
            r.append(Result("peak", "PASS" if peak <= rules["max_true_peak_db"] else "WARN",
                            f"{peak:.1f} dBTP (max {rules['max_true_peak_db']})"))

    cuts = scene_cuts(video, rules["scene_threshold"])
    shots = len(cuts) + 1
    avg = duration / shots if shots else duration
    r.append(Result("pacing", "PASS" if avg <= rules["max_avg_shot_s"] else "WARN",
                    f"{shots} shots, {avg:.1f}s average (max {rules['max_avg_shot_s']}s)"))

    if srt is not None:
        cues = parse_srt(srt)
        if not cues:
            r.append(Result("captions", "FAIL", f"no captions found in {srt.name}"))
        else:
            first = cues[0][0]
            r.append(Result("hook caption", "PASS" if first <= rules["hook_caption_by_s"] else "FAIL",
                            f"first caption at {first:.2f}s (by {rules['hook_caption_by_s']}s)"))
            long_cues = [c for c in cues if len(c[2]) > rules["max_caption_chars"]]
            r.append(Result("caption length", "PASS" if not long_cues else "WARN",
                            f"{len(long_cues)} of {len(cues)} captions over {rules['max_caption_chars']} characters"))
            words = sum(len(c[2].split()) for c in cues)
            span = max(c[1] for c in cues) - first
            wps = words / span if span > 0 else 0
            r.append(Result("speech pace", "PASS" if wps <= rules["max_words_per_second"] else "WARN",
                            f"{wps:.1f} words/s (max {rules['max_words_per_second']})"))
            overrun = max(c[1] for c in cues) - duration
            if overrun > 0.1:
                r.append(Result("caption timing", "FAIL", f"captions run {overrun:.1f}s past the end of the video"))
    return r


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("video", type=Path)
    ap.add_argument("--srt", type=Path)
    ap.add_argument("--rules", type=Path, help="JSON file overriding any default rule")
    ap.add_argument("--json", action="store_true", help="print results as JSON")
    args = ap.parse_args(argv)

    for tool in ("ffmpeg", "ffprobe"):
        if shutil.which(tool) is None:
            print(f"{tool} not found on PATH. Run the kit's setup first.", file=sys.stderr)
            return 2
    if not args.video.is_file():
        print(f"Video not found: {args.video}", file=sys.stderr)
        return 2
    if args.srt is not None and not args.srt.is_file():
        print(f"Captions file not found: {args.srt}", file=sys.stderr)
        return 2

    rules = dict(DEFAULT_RULES)
    if args.rules:
        rules.update(json.loads(args.rules.read_text(encoding="utf-8")))

    results = check(args.video, args.srt, rules)
    if args.json:
        print(json.dumps([asdict(x) for x in results], indent=2))
    else:
        for x in results:
            print(f"[{x.status}] {x.rule}: {x.detail}")
        fails = sum(x.status == "FAIL" for x in results)
        warns = sum(x.status == "WARN" for x in results)
        print(f"\n{fails} failed, {warns} warnings, {len(results) - fails - warns} passed.")
    return 1 if any(x.status == "FAIL" for x in results) else 0


if __name__ == "__main__":
    sys.exit(main())
