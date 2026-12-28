#!/usr/bin/env python3
"""Publish a bounded Hermes activity snapshot to the local Nooken plugin."""

import argparse
from collections import defaultdict
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
from threading import Lock, Thread
import time
from urllib.parse import urlsplit


PORT = 37453
EVENT_NAME = re.compile(r"[0-9]{20}-[0-9a-f]{32}\.json")
IDENTITY = re.compile(r"[0-9a-f]{64}")
PHASES = {"started": "thinking", "thinking": "thinking", "tool_started": "working", "tool": "working"}


class Feed:
    def __init__(self, directory):
        self.directory = directory
        self.started = time.time()
        self.acknowledged = self.started
        self.needs_setup = False

    def snapshot(self, now):
        sessions = {}
        prompts = defaultdict(set)
        children = {}
        questions = set()
        reply = None
        try:
            paths = sorted(path for path in self.directory.iterdir() if EVENT_NAME.fullmatch(path.name))
        except OSError:
            paths = []
        for path in paths[-96:]:
            try:
                with path.open("rb") as stream:
                    event = json.loads(stream.read(2049))
                age = now - event["time"]
                session = event["session"]
                if path.stat().st_size > 2048 or event["version"] != 1 or not -5 <= age <= 900 or not IDENTITY.fullmatch(session):
                    continue
                kind = event["kind"]
                if kind in ("child_started", "child_finished"):
                    child = event.get("child", "")
                    if not IDENTITY.fullmatch(child):
                        continue
                    if kind == "child_started":
                        children[child] = ["thinking", True]
                    elif child in children:
                        children[child] = ["idle", age < 5]
                        prompts.pop(child, None)
                    sessions.pop(child, None)
                elif kind in PHASES:
                    if session in children:
                        if children[session][1]:
                            children[session][0] = PHASES[kind]
                    else:
                        sessions[session] = PHASES[kind]
                        if kind == "started":
                            questions.discard(session)
                            prompts[session].discard("")
                elif kind == "waiting":
                    prompts[session].add(event.get("request", ""))
                elif kind == "resumed":
                    prompts[session].discard(event.get("request", ""))
                    if session not in children:
                        sessions[session] = "working"
                elif kind == "reply":
                    sessions.pop(session, None)
                    if event.get("question") is True and event["time"] > self.acknowledged:
                        questions.add(session)
                    if age < 8 and event["time"] >= self.started:
                        reply = event.get("preview", "")[:125]
                elif kind in ("ended", "failed", "interrupted"):
                    sessions.pop(session, None)
                    if kind != "ended":
                        questions.discard(session)
                        prompts.pop(session, None)
            except (OSError, ValueError, TypeError, KeyError):
                continue
        helpers = [{"id": child[:24], "phase": phase} for child, (phase, visible) in children.items() if visible][-3:]
        if self.needs_setup or questions or any(prompts.values()):
            phase = "attention"
        elif "working" in sessions.values() or helpers:
            phase = "working"
        elif sessions:
            phase = "thinking"
        elif reply is not None:
            phase = "speaking"
        else:
            phase = "idle"
        notice = "Hermes needs your attention in her dashboard." if phase == "attention" else None
        if self.needs_setup:
            notice = "Open the Hermes dashboard to connect a provider."
        if phase == "speaking":
            notice = f"Hermes · {reply}" if reply else "Hermes has a reply in her dashboard."
        return {"protocol": 1, "phase": phase, "helpers": helpers, "notice": notice}


def dashboard_url(value):
    if any(char.isspace() or char == "\\" for char in value):
        return False
    try:
        url = urlsplit(value)
        return bool(url.hostname and url.username is None and (
            url.scheme == "https" or (url.scheme == "http" and url.hostname in {"127.0.0.1", "localhost", "::1"})
        ))
    except ValueError:
        return False


def open_gateway(executable):
    if not executable:
        return None
    try:
        result = subprocess.run(
            [executable, "webapp", "--no-open"], stdin=subprocess.DEVNULL,
            stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True,
            errors="replace", timeout=90, check=True, env={**os.environ, "NO_COLOR": "1"},
        )
    except (OSError, subprocess.SubprocessError):
        return None
    prefix = "Open the Webapp and sign in with your dashboard account: "
    for raw in reversed(result.stdout.splitlines()):
        line = raw.strip().removeprefix(prefix)
        if not dashboard_url(line):
            continue
        url = urlsplit(line)
        if raw.strip().startswith(prefix) and not url.fragment:
            return line
        if url.hostname in {"127.0.0.1", "::1", "localhost"} and url.path == "/webapp/launch" and url.fragment.startswith("ticket="):
            return line
    return None


def watch_setup(feed, executable):
    while True:
        try:
            result = subprocess.run(
                [executable, "status"], stdin=subprocess.DEVNULL, stdout=subprocess.PIPE,
                stderr=subprocess.DEVNULL, text=True, errors="replace", timeout=8,
                check=True, env={**os.environ, "NO_COLOR": "1"},
            )
            for line in re.sub(r"\x1b\[[0-9;]*m", "", result.stdout).splitlines():
                name, _, value = line.strip().partition(":")
                if name == "Providers" and value.strip() not in ("", "unknown"):
                    feed.needs_setup = value.strip() == "none connected"
                    break
        except (OSError, subprocess.SubprocessError):
            pass
        time.sleep(15)


def serve(feed, executable, dashboard):
    opening = Lock()

    class Companion(BaseHTTPRequestHandler):
        def setup(self):
            self.request.settimeout(5)
            super().setup()

        def log_message(self, _format, *_args):
            pass

        def send_data(self, status, body=b"", content_type="text/plain; charset=utf-8", location=None):
            self.send_response(status)
            self.send_header("Content-Type", content_type)
            self.send_header("Content-Length", str(len(body)))
            self.send_header("Cache-Control", "no-store")
            self.send_header("Referrer-Policy", "no-referrer")
            self.send_header("X-Content-Type-Options", "nosniff")
            self.send_header("Content-Security-Policy", "default-src 'none'; frame-ancestors 'none'")
            if location:
                self.send_header("Location", location)
            self.end_headers()
            if body:
                self.wfile.write(body)

        def do_GET(self):
            if (self.headers.get("Host") != f"127.0.0.1:{PORT}" or self.headers.get("Origin") or
                    self.headers.get("Sec-Fetch-Site") not in (None, "none", "same-origin")):
                self.send_data(403)
            elif self.path == "/activity" and self.headers.get("Accept") == "application/json":
                if not dashboard and not (executable and shutil.which(executable)):
                    self.send_data(503, b"Install Hermes to connect the companion.")
                    return
                body = json.dumps(feed.snapshot(time.time()), ensure_ascii=False).encode("utf-8")
                self.send_data(200, body, "application/json")
            elif self.path == "/dashboard":
                if not opening.acquire(blocking=False):
                    self.send_data(503, b"Hermes is starting. Try again in a moment.")
                    return
                try:
                    location = dashboard or open_gateway(executable)
                    if location:
                        feed.acknowledged = time.time()
                        self.send_data(303, location=location)
                    else:
                        self.send_data(503, b"Could not open Hermes. Install Hermes with webapp support or configure its dashboard URL.")
                finally:
                    opening.release()
            else:
                self.send_data(404)

    with ThreadingHTTPServer(("127.0.0.1", PORT), Companion) as server:
        if executable and not dashboard:
            Thread(target=watch_setup, args=(feed, executable), daemon=True).start()
        print(f"Hermes companion listening at http://127.0.0.1:{PORT}", flush=True)
        server.serve_forever()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--dashboard-url", help="Use an existing HTTPS or loopback Hermes Webapp")
    parser.add_argument("--hermes", default=shutil.which("hermes") or str(Path.home() / ".local/bin/hermes"))
    args = parser.parse_args()
    if args.dashboard_url and not dashboard_url(args.dashboard_url):
        parser.error("Use an HTTPS URL or an HTTP loopback URL without credentials")
    profile = Path(os.environ.get("HERMES_HOME") or Path.home() / ".hermes").expanduser()
    serve(Feed(profile / "plugin-data/nooken/events"), args.hermes, args.dashboard_url)


if __name__ == "__main__":
    main()
