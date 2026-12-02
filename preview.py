#!/usr/bin/env python3
# usage: ./preview.py
#   builds once to surface broken links and anchors, then serves on the first free port and opens a browser
#   mkdocs.yml sets validation.anchors=warn, which is what makes renamed headings show up here

import os
import socket
import subprocess
import sys
import tempfile
import threading
import time
import webbrowser
from pathlib import Path

ROOT = Path(__file__).parent
PYTHON = ROOT / ".venv" / "bin" / "python"
MKDOCS = ROOT / ".venv" / "bin" / "mkdocs"


def free_port(lo=8001, hi=8020):
    for port in range(lo, hi + 1):
        with socket.socket() as s:
            try:
                s.bind(("127.0.0.1", port))
            except OSError:
                continue
            return port
    raise SystemExit(f"no free port in {lo}-{hi}")


def open_later(url, delay=2.0):
    def go():
        time.sleep(delay)
        try:
            webbrowser.open(url)
        except webbrowser.Error:
            pass  # no browser registered, the url is printed anyway

    threading.Thread(target=go, daemon=True).start()


def check_links():
    with tempfile.TemporaryDirectory() as tmp:  # throwaway, serve builds its own
        run = subprocess.run([MKDOCS, "build", "--site-dir", tmp], capture_output=True, text=True)
    bad = [ln for ln in (run.stderr + run.stdout).splitlines() if "WARNING" in ln]
    print("\n".join(bad) if bad else "links ok")


def main():
    os.chdir(ROOT)
    if not MKDOCS.exists():
        subprocess.run([sys.executable, "-m", "venv", ".venv"], check=True)
    subprocess.run([PYTHON, "-m", "pip", "install", "-q", "-r", "requirements.txt"], check=True)

    check_links()
    port = free_port()
    url = f"http://127.0.0.1:{port}"
    print(f"\n  {url}\n")
    open_later(url)
    return subprocess.run([MKDOCS, "serve", "--dev-addr", f"127.0.0.1:{port}"]).returncode


if __name__ == "__main__":
    raise SystemExit(main())
