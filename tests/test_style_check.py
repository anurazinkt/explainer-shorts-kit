"""Tests for the style checker. They make tiny test videos with ffmpeg."""
import importlib.util
import subprocess
import sys
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parents[1]
spec = importlib.util.spec_from_file_location(
    "style_check", ROOT / "plugin/skills/style-check/scripts/style_check.py")
sc = importlib.util.module_from_spec(spec)
sys.modules["style_check"] = sc
spec.loader.exec_module(sc)


def make_video(path: Path, w=1080, h=1920, seconds=30, cuts=12, volume_db=-14):
    """Video with `cuts` hard colour changes and a sine tone at roughly the given loudness."""
    seg = seconds / (cuts + 1)
    colors = ["red", "blue", "green", "yellow", "white", "black", "purple", "orange"]
    inputs, parts = [], []
    for i in range(cuts + 1):
        inputs += ["-f", "lavfi", "-i", f"color=c={colors[i % len(colors)]}:s={w}x{h}:r=30:d={seg}"]
        parts.append(f"[{i}:v]")
    audio = cuts + 1
    inputs += ["-f", "lavfi", "-i", f"sine=frequency=440:duration={seconds}"]
    graph = "".join(parts) + f"concat=n={cuts + 1}:v=1:a=0[v];[{audio}:a]loudnorm=I={volume_db}:TP=-2[a]"
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", *inputs, "-filter_complex", graph,
                    "-map", "[v]", "-map", "[a]", "-c:v", "libx264", "-pix_fmt", "yuv420p",
                    "-c:a", "aac", "-ar", "48000", str(path)], check=True)
    return path


def statuses(results):
    return {r.rule: r.status for r in results}


@pytest.fixture(scope="module")
def good_video(tmp_path_factory):
    return make_video(tmp_path_factory.mktemp("v") / "good.mp4")


def test_good_video_passes(good_video):
    s = statuses(sc.check(good_video, None, sc.DEFAULT_RULES))
    assert s["resolution"] == "PASS"
    assert s["frame rate"] == "PASS"
    assert s["length"] == "PASS"
    assert s["codec"] == "PASS"
    assert s["pacing"] == "PASS"
    assert s["loudness"] == "PASS"


def test_landscape_video_fails_resolution(tmp_path):
    v = make_video(tmp_path / "wide.mp4", w=1920, h=1080, seconds=5, cuts=2)
    assert statuses(sc.check(v, None, sc.DEFAULT_RULES))["resolution"] == "FAIL"


def test_slow_pacing_warns(tmp_path):
    v = make_video(tmp_path / "slow.mp4", seconds=30, cuts=1)
    assert statuses(sc.check(v, None, sc.DEFAULT_RULES))["pacing"] == "WARN"


def test_quiet_audio_warns(tmp_path):
    v = make_video(tmp_path / "quiet.mp4", seconds=10, cuts=4, volume_db=-30)
    assert statuses(sc.check(v, None, sc.DEFAULT_RULES))["loudness"] == "WARN"


def test_captions(tmp_path, good_video):
    srt = tmp_path / "c.srt"
    srt.write_text(
        "1\n00:00:00,200 --> 00:00:01,500\nWhat if you fell into\n\n"
        "2\n00:00:01,500 --> 00:00:03,000\nthe deepest hole on Earth?\n\n"
        "3\n00:00:03,000 --> 00:00:06,000\nThis caption line is definitely far too long to read\n",
        encoding="utf-8")
    s = statuses(sc.check(good_video, srt, sc.DEFAULT_RULES))
    assert s["hook caption"] == "PASS"
    assert s["caption length"] == "WARN"
    assert s["speech pace"] == "PASS"


def test_late_hook_fails(tmp_path, good_video):
    srt = tmp_path / "late.srt"
    srt.write_text("1\n00:00:03,000 --> 00:00:04,000\nHello there\n", encoding="utf-8")
    assert statuses(sc.check(good_video, srt, sc.DEFAULT_RULES))["hook caption"] == "FAIL"


def test_cli_exit_codes(tmp_path, good_video):
    assert sc.main([str(good_video)]) == 0
    assert sc.main([str(tmp_path / "missing.mp4")]) == 2
