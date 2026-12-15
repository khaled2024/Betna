#!/usr/bin/env python3
"""
Local yt-dlp download bridge for Baitna (Mramiro&Lailola).
Runs on your Mac (0.0.0.0:8787) so both the iOS Simulator (127.0.0.1)
and physical phones on the same home Wi-Fi can download YouTube videos
as iOS-compatible MP4 files.

Usage:
  python3 tool/yt_download_server.py
"""

from __future__ import annotations

from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import urlparse, parse_qs
import base64
import json
import os
import re
import shutil
import subprocess
import tempfile
import threading

PORT = int(os.environ.get("PORT") or os.environ.get("BAITNA_DL_PORT") or "8787")
API_KEY = (os.environ.get("BAITNA_API_KEY") or "").strip()
YT_ID_RE = re.compile(r"^[A-Za-z0-9_-]{6,20}$")
PCT_RE = re.compile(r"(\d+(?:\.\d+)?)%")


def _prepare_cookies_file() -> str | None:
    """Optional YT_COOKIES_B64 env var for cloud hosts if YouTube requests cookies."""
    b64 = (os.environ.get("YT_COOKIES_B64") or "").strip()
    if not b64:
        return None
    path = os.path.join(tempfile.gettempdir(), "baitna_yt_cookies.txt")
    try:
        with open(path, "wb") as fh:
            fh.write(base64.b64decode(b64))
        return path
    except Exception:
        return None


COOKIES_FILE = _prepare_cookies_file()

_PROGRESS_LOCK = threading.Lock()
_PROGRESS: dict[str, dict] = {}


def _set_progress(video_id: str, percent: float, stage: str):
    with _PROGRESS_LOCK:
        _PROGRESS[video_id] = {
            "percent": max(0.0, min(1.0, percent)),
            "stage": stage,
        }


def _clear_progress(video_id: str):
    with _PROGRESS_LOCK:
        _PROGRESS.pop(video_id, None)


def _get_progress(video_id: str) -> dict:
    with _PROGRESS_LOCK:
        return dict(_PROGRESS.get(video_id, {"percent": 0.0, "stage": "idle"}))


def find_yt_dlp() -> str:
    for candidate in (
        shutil.which("yt-dlp"),
        "/opt/homebrew/bin/yt-dlp",
        "/usr/local/bin/yt-dlp",
    ):
        if candidate and os.path.exists(candidate):
            return candidate
    raise FileNotFoundError("yt-dlp not found. Install it with: brew install yt-dlp")


def find_ffmpeg_dir() -> str | None:
    for candidate in (
        shutil.which("ffmpeg"),
        "/opt/homebrew/bin/ffmpeg",
        "/usr/local/bin/ffmpeg",
    ):
        if candidate and os.path.exists(candidate):
            return os.path.dirname(candidate)
    return None


class Handler(BaseHTTPRequestHandler):
    def log_message(self, fmt, *args):
        print(f"[baitna-dl] {self.address_string()} - {fmt % args}", flush=True)

    def _send_json(self, code: int, payload: dict):
        body = json.dumps(payload).encode("utf-8")
        self.send_response(code)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def _handle_sizes(self, video_id: str):
        url = f"https://www.youtube.com/watch?v={video_id}"
        try:
            yt_dlp = find_yt_dlp()
            cmd = [
                yt_dlp,
                "--dump-single-json",
                "--no-playlist",
                "--no-warnings",
                "--skip-download",
                url,
            ]
            if COOKIES_FILE:
                cmd.extend(["--cookies", COOKIES_FILE])
            proc = subprocess.run(
                cmd,
                stdout=subprocess.PIPE,
                stderr=subprocess.PIPE,
                text=True,
                timeout=20,
            )
            if proc.returncode != 0:
                self._send_json(502, {"ok": False, "sizes": {}})
                return

            info = json.loads(proc.stdout)
            duration = float(info.get("duration") or 0)
            formats = info.get("formats") or []

            def fmt_size(f: dict) -> int:
                s = f.get("filesize") or f.get("filesize_approx")
                if s:
                    return int(s)
                tbr = f.get("tbr") or f.get("vbr") or f.get("abr")
                if tbr and duration > 0:
                    return int(float(tbr) * 1000.0 / 8.0 * duration)
                return 0

            # Best m4a audio size for merged video+audio formats
            m4a_audios = [
                f for f in formats
                if f.get("ext") == "m4a"
                and f.get("vcodec") == "none"
                and f.get("acodec") not in (None, "none")
            ]
            audio_size = max((fmt_size(f) for f in m4a_audios), default=0)

            sizes: dict[str, int] = {}
            for target_h in (360, 480, 720, 1080):
                # Prefer H.264 mp4 video-only <= target_h + m4a audio
                v_candidates = [
                    f for f in formats
                    if f.get("ext") == "mp4"
                    and (f.get("vcodec") or "").startswith("avc1")
                    and f.get("acodec") in (None, "none")
                    and (f.get("height") or 0) <= target_h
                ]
                if v_candidates:
                    best_v = max(
                        v_candidates,
                        key=lambda f: (f.get("height") or 0, fmt_size(f)),
                    )
                    total = fmt_size(best_v) + audio_size
                    if total > 0:
                        sizes[str(target_h)] = total
                        continue

                # Fallback to muxed mp4 <= target_h
                muxed = [
                    f for f in formats
                    if f.get("ext") == "mp4"
                    and f.get("vcodec") not in (None, "none")
                    and f.get("acodec") not in (None, "none")
                    and (f.get("height") or 0) <= target_h
                ]
                if muxed:
                    best_m = max(
                        muxed,
                        key=lambda f: (f.get("height") or 0, fmt_size(f)),
                    )
                    total = fmt_size(best_m)
                    if total > 0:
                        sizes[str(target_h)] = total

            self._send_json(200, {"ok": True, "sizes": sizes})
        except Exception as exc:
            self._send_json(500, {"ok": False, "error": str(exc), "sizes": {}})

    def do_GET(self):
        parsed = urlparse(self.path)
        if parsed.path == "/health":
            self._send_json(200, {"ok": True, "service": "baitna-yt-dlp"})
            return

        if API_KEY:
            qs_auth = parse_qs(parsed.query)
            provided = (
                self.headers.get("X-Api-Key")
                or (qs_auth.get("key") or [""])[0]
            ).strip()
            if provided != API_KEY:
                self._send_json(401, {"error": "Unauthorized"})
                return

        if parsed.path == "/sizes":
            qs = parse_qs(parsed.query)
            video_id = (qs.get("id") or [""])[0].strip()
            if not YT_ID_RE.match(video_id):
                self._send_json(400, {"error": "Invalid YouTube video id"})
                return
            self._handle_sizes(video_id)
            return

        if parsed.path == "/progress":
            qs = parse_qs(parsed.query)
            video_id = (qs.get("id") or [""])[0].strip()
            if not YT_ID_RE.match(video_id):
                self._send_json(400, {"error": "Invalid YouTube video id"})
                return
            self._send_json(200, _get_progress(video_id))
            return

        if parsed.path != "/download":
            self._send_json(404, {"error": "Not found"})
            return

        qs = parse_qs(parsed.query)
        video_id = (qs.get("id") or [""])[0].strip()
        if not YT_ID_RE.match(video_id):
            self._send_json(400, {"error": "Invalid YouTube video id"})
            return

        raw_q = (qs.get("quality") or ["720"])[0].strip().lower().replace("p", "")
        max_height = int(raw_q) if raw_q in {"360", "480", "720", "1080"} else 720

        tmp_dir = tempfile.mkdtemp(prefix="baitna_yt_")
        out_tmpl = os.path.join(tmp_dir, "%(id)s.%(ext)s")
        url = f"https://www.youtube.com/watch?v={video_id}"

        try:
            yt_dlp = find_yt_dlp()
            _set_progress(video_id, 0.02, "preparing")
            fmt = (
                f"bv*[ext=mp4][vcodec^=avc1][height<={max_height}]+ba[ext=m4a]"
                f"/b[ext=mp4][height<={max_height}]/b[ext=mp4]/best"
            )
            cmd = [
                yt_dlp,
                "--no-playlist",
                "--no-warnings",
                "--newline",
                "--restrict-filenames",
                # Prefer H.264/AAC MP4 <= requested max_height so iOS & Android play natively.
                "-f",
                fmt,
                "--merge-output-format",
                "mp4",
                "-o",
                out_tmpl,
                url,
            ]
            ffmpeg_dir = find_ffmpeg_dir()
            if ffmpeg_dir:
                cmd.extend(["--ffmpeg-location", ffmpeg_dir])
            if COOKIES_FILE:
                cmd.extend(["--cookies", COOKIES_FILE])

            proc = subprocess.Popen(
                cmd,
                stdout=subprocess.PIPE,
                stderr=subprocess.STDOUT,
                text=True,
                bufsize=1,
            )
            tail_lines: list[str] = []
            stream_index = 0
            last_raw = 0.0
            assert proc.stdout is not None
            for line in proc.stdout:
                s = line.strip()
                if s:
                    tail_lines.append(s)
                    if len(tail_lines) > 12:
                        tail_lines.pop(0)
                if "[Merger]" in s or "Merging formats" in s:
                    _set_progress(video_id, 0.92, "merging")
                    continue
                if "[download]" in s:
                    m = PCT_RE.search(s)
                    if m:
                        pct = float(m.group(1))
                        # Separate video + audio downloads reset from 100% back to 0%.
                        if pct < last_raw - 30.0:
                            stream_index = min(stream_index + 1, 1)
                        last_raw = pct
                        if stream_index == 0:
                            # Video stream maps to 0.05 .. 0.78
                            overall = 0.05 + (pct / 100.0) * 0.73
                        else:
                            # Audio stream maps to 0.78 .. 0.90
                            overall = 0.78 + (pct / 100.0) * 0.12
                        _set_progress(video_id, overall, "downloading")

            ret = proc.wait(timeout=300)
            if ret != 0:
                err = "\n".join(tail_lines) or "yt-dlp failed"
                self._send_json(502, {"error": err[-400:]})
                return

            files = [
                os.path.join(tmp_dir, f)
                for f in os.listdir(tmp_dir)
                if f.endswith(".mp4") or not f.endswith(".part")
            ]
            if not files:
                self._send_json(500, {"error": "Output file missing"})
                return

            target = max(files, key=os.path.getsize)
            size = os.path.getsize(target)
            _set_progress(video_id, 0.95, "sending")

            self.send_response(200)
            self.send_header("Content-Type", "video/mp4")
            self.send_header("Content-Length", str(size))
            self.send_header("X-Quality", f"{max_height}p")
            self.end_headers()

            with open(target, "rb") as fh:
                while True:
                    chunk = fh.read(256 * 1024)
                    if not chunk:
                        break
                    self.wfile.write(chunk)
            _set_progress(video_id, 1.0, "done")
        except BrokenPipeError:
            pass
        except subprocess.TimeoutExpired:
            self._send_json(504, {"error": "Download timed out"})
        except Exception as exc:
            self._send_json(500, {"error": str(exc)})
        finally:
            _clear_progress(video_id)
            shutil.rmtree(tmp_dir, ignore_errors=True)


if __name__ == "__main__":
    server = ThreadingHTTPServer(("0.0.0.0", PORT), Handler)
    print(f"[baitna-dl] Listening on http://0.0.0.0:{PORT}", flush=True)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass
