#!/usr/bin/env python3
"""Preview the whole Typst site with incremental builds and live reload."""

import argparse
import http.server
import json
import mimetypes
import queue
import shutil
import stat
import subprocess
import threading
import time
import urllib.parse
from collections import OrderedDict
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CONTENT = ROOT / "content"
SITE = ROOT / "_site"
ASSETS = ROOT / "assets"
DEPS = ROOT / ".deps"
MAX_WATCHERS = 3

RELOAD_SCRIPT = rb"""<script data-preview-reload>
(function () {
  var source = new EventSource("/__events");
  var path = decodeURIComponent(location.pathname);
  if (!path.endsWith(".html")) path = path.replace(/\/?$/, "/index.html");
  source.addEventListener("reload", function (event) {
    var pages = JSON.parse(event.data);
    if (!pages || pages.includes(path)) location.reload();
  });
})();
</script>"""

mimetypes.add_type("font/woff2", ".woff2")
mimetypes.add_type("font/woff", ".woff")
mimetypes.add_type("text/javascript", ".js")
mimetypes.add_type("image/svg+xml", ".svg")


class ReloadHub:
    def __init__(self):
        self._clients = set()
        self._lock = threading.Lock()

    def subscribe(self):
        client = queue.Queue()
        with self._lock:
            self._clients.add(client)
        return client

    def unsubscribe(self, client):
        with self._lock:
            self._clients.discard(client)

    def broadcast(self, pages=None):
        event = f"event: reload\ndata: {json.dumps(pages)}\n\n".encode()
        with self._lock:
            clients = list(self._clients)
        for client in clients:
            client.put_nowait(event)


class PreviewHandler(http.server.BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"

    def log_message(self, *args):
        pass

    def do_GET(self):
        self.respond(head=False)

    def do_HEAD(self):
        self.respond(head=True)

    def respond(self, head):
        path = urllib.parse.urlsplit(self.path).path
        if path == "/__events":
            self.events(head)
            return

        target = self.lookup(path)
        if target is None:
            # Keep listening if a route is created or restored while open.
            data = b"<!doctype html><title>Not found</title><p>Page not found.</p>"
            self.send_content(404, "text/html", data + RELOAD_SCRIPT, head)
        else:
            self.file(target, head)

    def lookup(self, path):
        path = urllib.parse.unquote(path)
        base = ASSETS if path.startswith("/assets/") else SITE
        relative = path[len("/assets/") :] if base is ASSETS else path.lstrip("/")

        target = (base / relative).resolve()
        if not target.is_relative_to(base.resolve()):
            return None
        if target.is_dir():
            target /= "index.html"
        return target if target.is_file() else None

    def file(self, path, head):
        data = path.read_bytes()
        if path.suffix == ".html":
            data = data.replace(b"</body>", RELOAD_SCRIPT + b"</body>", 1)

        content_type = mimetypes.guess_type(path.name)[0] or "application/octet-stream"
        self.send_content(200, content_type, data, head)

    def send_content(self, code, content_type, data, head):
        if content_type.startswith("text/") or content_type in (
            "application/javascript",
            "application/json",
            "image/svg+xml",
        ):
            content_type += "; charset=utf-8"

        self.send_response(code)
        self.send_header("Content-Type", content_type)
        self.send_header("Content-Length", str(len(data)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        if not head:
            self.wfile.write(data)

    def events(self, head):
        if head:
            self.send_content(405, "text/plain", b"GET only\n", head)
            return

        self.send_response(200)
        self.send_header("Content-Type", "text/event-stream")
        self.send_header("Cache-Control", "no-cache")
        self.send_header("Connection", "keep-alive")
        self.send_header("Transfer-Encoding", "chunked")
        self.end_headers()

        client = self.server.hub.subscribe()
        try:
            self.chunk(b"retry: 500\n\n")
            while True:
                try:
                    event = client.get(timeout=15)
                except queue.Empty:
                    self.chunk(b": keepalive\n\n")
                else:
                    self.chunk(event)
        except OSError:
            pass
        finally:
            self.server.hub.unsubscribe(client)
            self.close_connection = True

    def chunk(self, data):
        self.wfile.write(f"{len(data):X}\r\n".encode() + data + b"\r\n")
        self.wfile.flush()


def is_page(path):
    return (
        path.name == "index.typ"
        and path.is_relative_to(CONTENT)
        and not any(part.startswith("_") for part in path.relative_to(CONTENT).parts)
    )


def page_output(page):
    return SITE / page.relative_to(CONTENT).with_suffix(".html")


def page_deps(page):
    return DEPS / page.relative_to(CONTENT).with_suffix(".d")


def start_typst(page):
    if not shutil.which("typst"):
        raise SystemExit("typst not found on PATH")

    output = page_output(page)
    deps = page_deps(page)
    output.parent.mkdir(parents=True, exist_ok=True)
    deps.parent.mkdir(parents=True, exist_ok=True)
    # Typst writes the depfile after a successful compile. Keep the previous
    # HTML available until then, even if the first edit has a syntax error.
    deps.unlink(missing_ok=True)

    process = subprocess.Popen(
        [
            "typst",
            "watch",
            "--no-serve",
            "--root",
            "..",
            "--features",
            "html",
            "--format",
            "html",
            "--deps",
            str(deps),
            "--deps-format",
            "make",
            str(page),
            str(output.relative_to(ROOT)),
        ],
        cwd=ROOT,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        text=True,
        bufsize=1,
    )

    def pump():
        for line in process.stdout:
            print(f"[typst] {line.rstrip()}", flush=True)

    threading.Thread(target=pump, daemon=True).start()
    return process


def snapshot(paths):
    files = {}
    for path in paths:
        try:
            info = path.stat()
        except FileNotFoundError:
            # Editors can replace a file between the directory scan and stat.
            continue
        if stat.S_ISREG(info.st_mode):
            files[path] = (info.st_mtime_ns, info.st_ctime_ns)
    return files


def site_sources():
    return snapshot(
        [
            ROOT / "config.typ",
            ROOT / "Makefile",
            ROOT / "package-lock.json",
            *CONTENT.rglob("*"),
            *ASSETS.rglob("*"),
        ]
    )


def site_outputs():
    return snapshot([*SITE.rglob("index.html"), *(SITE / "assets").rglob("*")])


def changed_paths(before, after):
    return {
        path for path in before.keys() | after.keys()
        if before.get(path) != after.get(path)
    }


def stop_process(process):
    process.terminate()
    process.wait()


def update_watchers(watchers, starting, changed, sources):
    edited = {path for path in changed & sources.keys() if is_page(path)}
    recent = [page for page in watchers if page not in changed]
    recent.extend(sorted(edited, key=sources.get))
    wanted = recent[-MAX_WATCHERS:]

    # Typst starts listening only after the initial compile. Restart a cold
    # watcher if its input or a shared file changed during that compile.
    restart = starting if changed - edited else starting & edited
    for page in list(watchers):
        if page not in wanted or page in restart:
            stop_process(watchers.pop(page))

    for page in wanted:
        if page in watchers:
            watchers.move_to_end(page)
        else:
            print(f"[preview] watching {page.relative_to(ROOT)}", flush=True)
            watchers[page] = start_typst(page)


def build(target, changed=(), watchers=()):
    command = ["make", "--no-print-directory", target]
    # Each HTML file has one writer, even on a shared template change.
    for page in watchers:
        command.extend(["-o", page_output(page).relative_to(ROOT)])
    # A save during compilation may predate the resulting HTML. Tell Make about
    # it under both the source path and Typst's --root .. depfile spelling.
    for path in changed:
        relative = path.relative_to(ROOT)
        command.extend(["-W", relative, "-W", Path("..") / ROOT.name / relative])
    if subprocess.run(command, cwd=ROOT).returncode:
        print("[preview] build failed, waiting for edits", flush=True)


def reload_site(hub, updated):
    if any(path.is_relative_to(SITE / "assets") for path in updated):
        hub.broadcast()
    elif updated:
        hub.broadcast(["/" + path.relative_to(SITE).as_posix() for path in updated])


def watch_site(hub, sources):
    outputs = site_outputs()
    previous = sources
    watchers = OrderedDict()
    starting = set()
    index = None
    index_at = None
    try:
        while True:
            time.sleep(0.08)
            current = site_sources()
            if current != previous:
                previous = current
                continue

            changed = changed_paths(sources, current)
            exited = {
                page for page, proc in watchers.items() if proc.poll() is not None
            }
            for page in exited:
                del watchers[page]
            if changed or exited:
                sources = current
                active = set(watchers)
                update_watchers(watchers, starting, changed, sources)
                # A save to an already watched page needs no Make invocation.
                still_watched = active.intersection(watchers)
                if exited or changed - still_watched:
                    build("render", (changed | exited) & current.keys(), watchers)

            starting = {page for page in watchers if not page_deps(page).exists()}
            rendered = site_outputs()
            updated = changed_paths(outputs, rendered)
            outputs = rendered
            reload_site(hub, updated)

            if any(path.name == "index.html" for path in updated) or (
                ROOT / "package-lock.json" in changed
            ):
                index_at = time.monotonic() + 0.75
            if index is not None and index.poll() is not None:
                index = None
            if index is None and index_at is not None and time.monotonic() >= index_at:
                index = subprocess.Popen(
                    ["make", "--no-print-directory", "preview-index"], cwd=ROOT
                )
                index_at = None
    finally:
        for process in watchers.values():
            stop_process(process)
        if index is not None:
            index.wait()


def serve(server):
    sources = site_sources()
    build("html")
    server.hub = ReloadHub()
    host, port = server.server_address
    print(f"[preview] serving http://{host}:{port}/ (Ctrl+C to stop)", flush=True)
    threading.Thread(target=server.serve_forever, daemon=True).start()
    try:
        watch_site(server.hub, sources)
    finally:
        server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--port", type=int, default=8000, help="HTTP port (default: 8000)"
    )
    parser.add_argument(
        "--host", default="127.0.0.1", help="bind address (default: 127.0.0.1)"
    )
    args = parser.parse_args()
    try:
        server = http.server.ThreadingHTTPServer((args.host, args.port), PreviewHandler)
    except OSError as exc:
        raise SystemExit(f"cannot listen on {args.host}:{args.port}: {exc}") from None
    try:
        with server:
            serve(server)
    except KeyboardInterrupt:
        pass
    print("\n[preview] stopped")


if __name__ == "__main__":
    main()
