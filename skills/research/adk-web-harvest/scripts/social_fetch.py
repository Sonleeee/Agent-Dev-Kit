"""
social_fetch.py - Headless multi-platform social & video extractor for ADK.
Uses yt-dlp, ffmpeg/ffprobe, and gallery-dl (from PATH or via uvx) to produce
clean Markdown reports, contact-sheet frame grids, audio extracts, or galleries
without launching an interactive browser UI.
"""

import argparse
import html as html_lib
import importlib.util
import json
import os
import re
import shutil
import subprocess
import sys
from pathlib import Path
from typing import List, Optional, Tuple
from urllib.parse import urlparse


SOCIAL_DOMAINS = {
    "youtube": ("youtube.com", "youtu.be", "music.youtube.com"),
    "tiktok": ("tiktok.com", "vm.tiktok.com", "vt.tiktok.com"),
    "instagram": ("instagram.com", "instagr.am"),
    "facebook": ("facebook.com", "fb.watch", "fb.com", "m.facebook.com"),
    "x": ("x.com", "twitter.com", "t.co"),
}


def detect_platform(url: str) -> str:
    """Classify social platform from URL hostname."""
    host = urlparse(url).netloc.lower().lstrip("www.")
    for platform, domains in SOCIAL_DOMAINS.items():
        if any(host == d or host.endswith("." + d) for d in domains):
            return platform
    return "other"


def resolve_tool_cmd(tool_name: str, uvx_package: Optional[str] = None) -> Optional[List[str]]:
    """Return command prefix from PATH, or fallback via uvx if uv is available."""
    found = shutil.which(tool_name)
    if found:
        return [found]
    uv_bin = shutil.which("uv")
    if uv_bin and uvx_package:
        return [uv_bin, "tool", "run", "--from", uvx_package, tool_name]
    return None


def resolve_ffmpeg_cmd() -> Optional[List[str]]:
    """Resolve ffmpeg binary from PATH or imageio-ffmpeg via uv."""
    found = shutil.which("ffmpeg")
    if found:
        return [found]
    uv_bin = shutil.which("uv")
    if not uv_bin:
        return None
    probe = subprocess.run(
        [uv_bin, "run", "--with", "imageio-ffmpeg", "python", "-c", "import imageio_ffmpeg; print(imageio_ffmpeg.get_ffmpeg_exe())"],
        capture_output=True,
        text=True,
    )
    if probe.returncode == 0:
        exe_path = probe.stdout.strip().splitlines()[-1].strip()
        if exe_path and Path(exe_path).exists():
            return [exe_path]
    return None


def run_cmd(cmd: List[str], cwd: Optional[Path] = None) -> Tuple[int, str, str]:
    """Run subprocess with UTF-8 output capture."""
    env = os.environ.copy()
    env.setdefault("PYTHONIOENCODING", "utf-8")
    proc = subprocess.run(
        cmd,
        cwd=str(cwd) if cwd else None,
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
        env=env,
    )
    return proc.returncode, proc.stdout, proc.stderr


def clean_vtt_to_text(vtt_path: Path) -> str:
    """Convert .vtt subtitle file into deduplicated readable lines with rough timestamps."""
    raw = vtt_path.read_text(encoding="utf-8", errors="replace")
    lines_out: List[str] = []
    current_ts = ""
    prev_line = ""
    ts_pattern = re.compile(r"^(\d{2}:\d{2}:\d{2}|\d{2}:\d{2})\.\d{3}\s*-->")

    for raw_line in raw.splitlines():
        line = raw_line.strip()
        if not line or line.startswith(("WEBVTT", "Kind:", "Language:", "NOTE", "STYLE")):
            continue
        ts_match = ts_pattern.match(line)
        if ts_match:
            current_ts = ts_match.group(1)
            continue
        if line.isdigit():
            continue
        cleaned = re.sub(r"<[^>]+>", "", line)
        cleaned = html_lib.unescape(cleaned).strip()
        if not cleaned or cleaned == prev_line:
            continue
        prev_line = cleaned
        if current_ts:
            lines_out.append(f"[{current_ts}] {cleaned}")
            current_ts = ""
        else:
            lines_out.append(cleaned)
    return "\n".join(lines_out)


def pick_best_vtt(sub_dir: Path, preferred_langs: Tuple[str, ...] = ("vi", "vi-orig", "en-orig", "en")) -> Optional[Path]:
    """Select the cleanest available VTT subtitle file preferring vi then original en."""
    vtts = sorted(sub_dir.glob("*.vtt"))
    if not vtts:
        return None
    for lang in preferred_langs:
        for p in vtts:
            if f".{lang}." in p.name.lower() or p.stem.lower().endswith(f".{lang}"):
                return p
    return vtts[0]


def format_duration(seconds: Optional[float]) -> str:
    """Format seconds as HH:MM:SS or MM:SS."""
    if not seconds:
        return "unknown"
    total = int(seconds)
    h, rem = divmod(total, 3600)
    m, s = divmod(rem, 60)
    return f"{h:02d}:{m:02d}:{s:02d}" if h else f"{m:02d}:{s:02d}"


def build_cookie_args(cookies: Optional[str], cookies_browser: Optional[str]) -> List[str]:
    """Build yt-dlp/gallery-dl cookie arguments when provided."""
    args: List[str] = []
    if cookies:
        args.extend(["--cookies", cookies])
    if cookies_browser:
        args.extend(["--cookies-from-browser", cookies_browser])
    return args


def fetch_metadata_and_subs(
    yt_dlp_cmd: List[str],
    url: str,
    out_dir: Path,
    cookie_args: List[str],
) -> Tuple[Optional[dict], Optional[Path], str]:
    """Fetch JSON metadata and subtitles without downloading media."""
    cmd = (
        yt_dlp_cmd
        + [
            "--skip-download",
            "--no-simulate",
            "--ignore-errors",
            "--write-subs",
            "--write-auto-subs",
            "--sub-langs",
            "vi,vi-orig,en-orig,en",
            "--sub-format",
            "vtt",
            "--sleep-subtitles",
            "1",
            "--dump-single-json",
            "--no-warnings",
            "-o",
            str(out_dir / "source.%(ext)s"),
        ]
        + cookie_args
        + [url]
    )
    code, out, err = run_cmd(cmd)
    if not out.strip():
        return None, None, err.strip() or f"yt-dlp exited with code {code}"
    try:
        meta = json.loads(out.splitlines()[-1])
    except json.JSONDecodeError:
        return None, None, err.strip() or f"Failed to parse yt-dlp JSON output (exit {code})."
    if not isinstance(meta, dict):
        return None, None, err.strip() or f"yt-dlp returned no metadata (exit {code})."
    if code != 0 and err.strip():
        print(f"[WARN] yt-dlp subtitle warning (exit {code}): {err.strip()}", file=sys.stderr)
    vtt_file = pick_best_vtt(out_dir)
    return meta, vtt_file, ""


def write_markdown_report(
    out_path: Path,
    url: str,
    platform: str,
    meta: dict,
    transcript_text: str,
    extra_artifacts: List[str],
) -> None:
    """Write structured Markdown summary ready for LLM ingestion."""
    title = meta.get("title") or "Untitled"
    uploader = meta.get("uploader") or meta.get("channel") or "Unknown"
    duration = format_duration(meta.get("duration"))
    upload_date = meta.get("upload_date") or "Unknown"
    description = (meta.get("description") or "").strip()
    chapters = meta.get("chapters") or []

    parts = [
        f"# {title}",
        "",
        f"- **Platform:** `{platform}`",
        f"- **URL:** {url}",
        f"- **Author / Channel:** {uploader}",
        f"- **Duration:** `{duration}` | **Date:** `{upload_date}`",
    ]
    if extra_artifacts:
        parts.append("- **Generated Artifacts:** " + ", ".join(f"`{a}`" for a in extra_artifacts))
    if description:
        parts.extend(["", "## Description", "", description])
    if chapters:
        parts.extend(["", "## Chapters", ""])
        for ch in chapters:
            ts = format_duration(ch.get("start_time"))
            parts.append(f"- `{ts}` {ch.get('title', '').strip()}")
    if transcript_text:
        parts.extend(["", "## Transcript", "", transcript_text])
    else:
        parts.extend(["", "## Transcript", "", "_No subtitles available; use `--mode frames` or `--mode audio`._"])

    out_path.write_text("\n".join(parts) + "\n", encoding="utf-8")


def generate_contact_sheets(
    ffmpeg_cmd: List[str],
    video_path: Path,
    out_dir: Path,
    duration: float,
    max_sheets: int = 6,
) -> List[Path]:
    """Extract evenly spaced 4x4 contact sheets using fast keyframe seeking."""
    cols, rows = 4, 4
    per_sheet = cols * rows
    total_frames = max(4, min(max_sheets * per_sheet, max(16, int(duration // 5) if duration > 0 else 16)))
    interval = max(1.0, duration / total_frames) if duration > 0 else 5.0

    tmp_dir = out_dir / "_frames_tmp"
    shutil.rmtree(tmp_dir, ignore_errors=True)
    tmp_dir.mkdir(parents=True, exist_ok=True)

    try:
        for idx in range(total_frames):
            ts = min(duration - 0.5, idx * interval) if duration > 1 else idx * interval
            frame_out = tmp_dir / f"f_{idx + 1:04d}.jpg"
            seek_cmd = ffmpeg_cmd + [
                "-y",
                "-ss",
                f"{max(0.0, ts):.2f}",
                "-i",
                str(video_path),
                "-frames:v",
                "1",
                "-vf",
                "scale=480:-1",
                "-q:v",
                "4",
                str(frame_out),
            ]
            code, _, _ = run_cmd(seek_cmd)
            if code != 0 and idx == 0:
                raise RuntimeError("ffmpeg fast-seek failed on first frame.")

        pattern = out_dir / "sheet_%02d.jpg"
        tile_cmd = ffmpeg_cmd + [
            "-y",
            "-i",
            str(tmp_dir / "f_%04d.jpg"),
            "-vf",
            f"tile={cols}x{rows}:padding=4:color=black",
            "-q:v",
            "3",
            str(pattern),
        ]
        code, _, err = run_cmd(tile_cmd)
        if code != 0:
            raise RuntimeError(f"ffmpeg failed tiling contact sheets: {err}")
    finally:
        shutil.rmtree(tmp_dir, ignore_errors=True)

    sheets = sorted(out_dir.glob("sheet_*.jpg"))
    print(f"[INFO] Contact sheets: {len(sheets)} file(s), ~1 frame every {interval:.1f}s ({cols}x{rows} grid/sheet).")
    return sheets


_TRANSCRIBE_WORKER = r'''
import os, sys
from pathlib import Path

audio_path, out_path_str, prefer_gpu_flag = sys.argv[1], sys.argv[2], sys.argv[3]
out_path = Path(out_path_str)
prefer_gpu = prefer_gpu_flag == "1"

if prefer_gpu:
    for sp in sys.path:
        nvidia_dir = Path(sp) / "nvidia"
        if nvidia_dir.is_dir():
            for bin_dir in nvidia_dir.glob("*/bin"):
                os.environ["PATH"] = str(bin_dir) + os.pathsep + os.environ.get("PATH", "")
                if hasattr(os, "add_dll_directory"):
                    os.add_dll_directory(str(bin_dir))

from faster_whisper import WhisperModel

used = ""
model = None
if prefer_gpu:
    try:
        model = WhisperModel("small", device="cuda", compute_type="float16")
        probe_segs, _ = model.transcribe(audio_path, vad_filter=True, clip_timestamps="0,5")
        list(probe_segs)
        used = "cuda/float16"
    except Exception as exc:
        print(f"[WARN] CUDA STT unavailable ({exc}); falling back to CPU int8.", file=sys.stderr, flush=True)

if model is None:
    threads = min(12, os.cpu_count() or 4)
    model = WhisperModel("small", device="cpu", compute_type="int8", cpu_threads=threads)
    used = "cpu/int8"

print(f"[INFO] Transcribing with {used} (model=small)...", flush=True)
segments, info = model.transcribe(
    audio_path,
    vad_filter=True,
    beam_size=2 if used.startswith("cuda") else 1,
)

count = 0
with out_path.open("w", encoding="utf-8") as f:
    f.write(f"# Transcript ({info.language}, {used})\n\n")
    f.flush()
    for seg in segments:
        m, s = divmod(int(seg.start), 60)
        h, m = divmod(m, 60)
        ts = f"{h:02d}:{m:02d}:{s:02d}" if h else f"{m:02d}:{s:02d}"
        text = seg.text.strip()
        if text:
            f.write(f"[{ts}] {text}\n")
            count += 1
            if count % 25 == 0:
                f.flush()
                print(f"[PROGRESS] {ts} ({count} segments)", flush=True)

print(f"[OK] Transcribed {count} segments -> {out_path}", flush=True)
'''


def detect_nvidia_gpu() -> Optional[str]:
    """Detect an available NVIDIA GPU via nvidia-smi before selecting STT backend."""
    nvidia_smi = shutil.which("nvidia-smi")
    if not nvidia_smi:
        return None
    try:
        proc = subprocess.run(
            [nvidia_smi, "--query-gpu=name", "--format=csv,noheader"],
            capture_output=True,
            text=True,
            timeout=5,
        )
    except Exception:
        return None
    if proc.returncode != 0:
        return None
    gpus = [line.strip() for line in proc.stdout.splitlines() if line.strip()]
    return gpus[0] if gpus else None


_STT_VENV_DIR = Path.home() / ".cache" / "adk-web-harvest" / "stt-venv"
_STT_CPU_DEPS = ("faster-whisper==1.2.1", "ctranslate2==4.9.2")
_STT_GPU_DEPS = ("nvidia-cublas-cu12==12.9.2.10", "nvidia-cudnn-cu12==9.29.0.40")


def _has_module(module_name: str) -> bool:
    """Safely check whether a module can be imported in the current Python."""
    try:
        return importlib.util.find_spec(module_name) is not None
    except ModuleNotFoundError:
        return False


def _venv_python(venv_dir: Path) -> Path:
    """Return the Python executable path inside a virtualenv."""
    return venv_dir / ("Scripts/python.exe" if os.name == "nt" else "bin/python")


def _probe_stt_python(py_exe: Path, require_gpu: bool) -> bool:
    """Return True if py_exe can import faster_whisper (and CUDA libs when required)."""
    if not py_exe.exists():
        return False
    check = "import faster_whisper"
    if require_gpu:
        check += ", nvidia.cublas, nvidia.cudnn"
    proc = subprocess.run([str(py_exe), "-c", check], capture_output=True)
    return proc.returncode == 0


def _ensure_stt_venv(uv_bin: str, prefer_gpu: bool) -> Optional[Path]:
    """Ensure a dedicated, version-pinned STT virtualenv exists and return its Python."""
    py_exe = _venv_python(_STT_VENV_DIR)
    if _probe_stt_python(py_exe, require_gpu=prefer_gpu):
        return py_exe

    _STT_VENV_DIR.parent.mkdir(parents=True, exist_ok=True)
    if not py_exe.exists():
        venv_proc = subprocess.run([uv_bin, "venv", str(_STT_VENV_DIR)])
        if venv_proc.returncode != 0 or not py_exe.exists():
            return None

    deps = list(_STT_CPU_DEPS) + (list(_STT_GPU_DEPS) if prefer_gpu else [])
    install_proc = subprocess.run([uv_bin, "pip", "install", "--python", str(py_exe), *deps])
    if install_proc.returncode != 0 and prefer_gpu:
        print("[WARN] GPU STT package install failed; retrying CPU-only pinned deps.", file=sys.stderr)
        install_proc = subprocess.run([uv_bin, "pip", "install", "--python", str(py_exe), *_STT_CPU_DEPS])
    if install_proc.returncode != 0:
        return None
    return py_exe


def transcribe_audio(audio_path: Path, out_dir: Path) -> Optional[Path]:
    """Transcribe audio with GPU-first faster-whisper, falling back to CPU if no GPU is found."""
    gpu_name = detect_nvidia_gpu()
    prefer_gpu = gpu_name is not None
    if prefer_gpu:
        print(f"[INFO] GPU detected: {gpu_name} -> prioritizing CUDA STT.")
    else:
        print("[INFO] No NVIDIA GPU detected -> falling back to CPU int8 STT.")

    has_local_fw = _has_module("faster_whisper")
    has_local_gpu = _has_module("nvidia.cublas") and _has_module("nvidia.cudnn")
    uv_bin = shutil.which("uv")

    runner: Optional[List[str]] = None
    if has_local_fw and (not prefer_gpu or has_local_gpu):
        runner = [sys.executable]
    elif uv_bin:
        venv_py = _ensure_stt_venv(uv_bin, prefer_gpu=prefer_gpu)
        if venv_py:
            runner = [str(venv_py)]
    if runner is None and has_local_fw:
        runner = [sys.executable]
    if runner is None:
        print("[WARN] Skipping STT: faster-whisper and uv are unavailable.", file=sys.stderr)
        return None

    transcript_path = out_dir / "transcript.md"
    cmd = runner + ["-c", _TRANSCRIBE_WORKER, str(audio_path), str(transcript_path), "1" if prefer_gpu else "0"]
    proc = subprocess.run(cmd)
    if proc.returncode != 0 and prefer_gpu:
        print("[WARN] GPU STT runner failed; retrying with CPU fallback.", file=sys.stderr)
        cpu_cmd = runner + ["-c", _TRANSCRIBE_WORKER, str(audio_path), str(transcript_path), "0"]
        proc = subprocess.run(cpu_cmd)

    if proc.returncode != 0 or not transcript_path.exists():
        print("[WARN] Audio transcription failed; raw audio artifact preserved.", file=sys.stderr)
        return None
    return transcript_path


def main() -> int:
    parser = argparse.ArgumentParser(description="Headless multi-platform social & video fetcher")
    parser.add_argument("--url", required=True, help="Target social or video URL")
    parser.add_argument("--mode", choices=["text", "frames", "audio", "gallery"], default="text", help="Extraction mode")
    parser.add_argument("--out-dir", default=None, help="Output directory (default: .agents/runtime/social/<id>)")
    parser.add_argument("--cookies", default=None, help="Path to cookies.txt")
    parser.add_argument("--cookies-from-browser", default=None, help="Browser name for cookies (e.g. chrome, edge, firefox)")
    parser.add_argument("--max-sheets", type=int, default=6, help="Max 4x4 contact sheets to generate in frames mode")
    args = parser.parse_args()

    platform = detect_platform(args.url)
    slug = re.sub(r"[^a-zA-Z0-9_-]+", "_", args.url.split("/")[-1] or platform)[:40].strip("_") or platform
    out_dir = Path(args.out_dir) if args.out_dir else Path(".agents") / "runtime" / "social" / slug
    out_dir.mkdir(parents=True, exist_ok=True)
    cookie_args = build_cookie_args(args.cookies, args.cookies_from_browser)

    if args.mode == "gallery":
        gallery_cmd = resolve_tool_cmd("gallery-dl", "gallery-dl")
        if not gallery_cmd:
            print("[BLOCKED] gallery-dl not found and uv is unavailable.", file=sys.stderr)
            return 2
        cmd = gallery_cmd + ["-D", str(out_dir / "gallery")] + cookie_args + [args.url]
        code, out, err = run_cmd(cmd)
        if code != 0:
            print(f"[FALLBACK_NEEDED] gallery-dl failed ({platform}): {err.strip()}", file=sys.stderr)
            return 3
        files = sorted(str(p) for p in (out_dir / "gallery").rglob("*") if p.is_file())
        print(json.dumps({"platform": platform, "mode": "gallery", "files": files[:30], "total_files": len(files)}, ensure_ascii=False))
        return 0

    yt_dlp_cmd = resolve_tool_cmd("yt-dlp", "yt-dlp")
    if not yt_dlp_cmd:
        print("[BLOCKED] yt-dlp not found and uv is unavailable.", file=sys.stderr)
        return 2

    meta, vtt_file, err = fetch_metadata_and_subs(yt_dlp_cmd, args.url, out_dir, cookie_args)
    if not meta:
        print(f"[FALLBACK_NEEDED] yt-dlp could not extract '{platform}' URL (may be text-only FB post or login-walled).\nDetail: {err}", file=sys.stderr)
        return 3

    transcript_text = clean_vtt_to_text(vtt_file) if vtt_file else ""
    extra_artifacts: List[str] = []

    if args.mode == "audio":
        ffmpeg_cmd = resolve_ffmpeg_cmd()
        if not ffmpeg_cmd:
            print("[BLOCKED] ffmpeg not found and uv is unavailable.", file=sys.stderr)
            return 2
        audio_tpl = str(out_dir / "audio.%(ext)s")
        dl_cmd = yt_dlp_cmd + [
            "-x",
            "--audio-format",
            "mp3",
            "--audio-quality",
            "5",
            "--ffmpeg-location",
            ffmpeg_cmd[0],
            "-o",
            audio_tpl,
        ] + cookie_args + [args.url]
        code, _, dl_err = run_cmd(dl_cmd)
        if code != 0:
            print(f"[ERROR] Audio download failed: {dl_err}", file=sys.stderr)
            return 4
        audio_files = sorted(out_dir.glob("audio.*"))
        extra_artifacts.extend(str(p) for p in audio_files)
        if not transcript_text and audio_files:
            stt_path = transcribe_audio(audio_files[0], out_dir)
            if stt_path:
                extra_artifacts.append(str(stt_path))
                raw_lines = stt_path.read_text(encoding="utf-8", errors="replace").splitlines()
                transcript_text = "\n".join(line for line in raw_lines if not line.startswith("# Transcript")).strip()

    elif args.mode == "frames":
        ffmpeg_cmd = resolve_ffmpeg_cmd()
        if not ffmpeg_cmd:
            print("[BLOCKED] ffmpeg not found and uv is unavailable.", file=sys.stderr)
            return 2
        video_tpl = str(out_dir / "video.%(ext)s")
        dl_cmd = yt_dlp_cmd + [
            "-f",
            "bv*[height<=720][ext=mp4]+ba[ext=m4a]/b[height<=720]/b",
            "--merge-output-format",
            "mp4",
            "--ffmpeg-location",
            ffmpeg_cmd[0],
            "-o",
            video_tpl,
        ] + cookie_args + [args.url]
        code, _, dl_err = run_cmd(dl_cmd)
        if code != 0:
            print(f"[ERROR] Video download failed: {dl_err}", file=sys.stderr)
            return 4
        video_files = sorted(out_dir.glob("video.*"))
        if not video_files:
            print("[ERROR] Video file missing after download.", file=sys.stderr)
            return 4
        duration = float(meta.get("duration") or 0)
        sheets = generate_contact_sheets(ffmpeg_cmd, video_files[0], out_dir, duration, max_sheets=max(1, args.max_sheets))
        extra_artifacts.extend(str(s) for s in sheets)

    report_path = out_dir / "report.md"
    write_markdown_report(report_path, args.url, platform, meta, transcript_text, extra_artifacts)
    print(f"[OK] Saved report: {report_path}")
    for art in extra_artifacts:
        print(f"[ARTIFACT] {art}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
