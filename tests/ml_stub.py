"""Isolated ML error-path stub for ReVive E2E tests.

This stub is ONLY for failure-path testing (D3 approval). It must never be used
for happy-path predictions or integration checks; those always use the real
model service.

Modes are selected by the request's `stress_level` value:

    1.1  malformed JSON body
    2.2  valid JSON missing `risk_level`
    3.3  invalid risk level (`Critical`)
    4.4  JSON `null`
    5.5  wrong type for `risk_level` (number)
    6.6  valid JSON missing `model_version`
    7.7  HTTP 503 response
    8.8  delayed response (backend timeout)
    9.9  abrupt connection close (transport failure)
    0.5  HTTP 500 response (ml_service_error)
    else valid Low response (sanity only; not used for happy paths)

Usage:
    py -3.11 tests/ml_stub.py --host 127.0.0.1 --port 8001
"""

from __future__ import annotations

import argparse
import json
import threading
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

PREDICT_CALLS = 0
_LOCK = threading.Lock()


class Handler(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"

    def log_message(self, *args) -> None:  # keep test output quiet
        return

    def _send(self, status: int, body: bytes) -> None:
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        try:
            self.wfile.write(body)
        except (BrokenPipeError, ConnectionResetError):
            pass

    def _read_chunked(self) -> bytes:
        chunks: list[bytes] = []
        while True:
            line = self.rfile.readline().strip()
            if not line:
                break
            size = int(line.split(b";")[0], 16)
            if size == 0:
                self.rfile.readline()
                break
            chunks.append(self.rfile.read(size))
            self.rfile.read(2)
        return b"".join(chunks)

    def do_GET(self) -> None:  # noqa: N802 - stdlib naming
        if self.path == "/__stats":
            with _LOCK:
                calls = PREDICT_CALLS
            self._send(200, json.dumps({"predict_calls": calls}).encode("utf-8"))
        elif self.path == "/health":
            self._send(200, json.dumps({"status": "ok"}).encode("utf-8"))
        else:
            self._send(404, b'{"error":"not_found"}')

    def do_POST(self) -> None:  # noqa: N802 - stdlib naming
        global PREDICT_CALLS

        if self.path != "/predict":
            self._send(404, b'{"error":"not_found"}')
            return

        with _LOCK:
            PREDICT_CALLS += 1

        length = int(self.headers.get("Content-Length", "0"))
        if self.headers.get("Transfer-Encoding", "").lower() == "chunked":
            raw = self._read_chunked()
        else:
            raw = self.rfile.read(length) if length else b""

        try:
            payload = json.loads(raw)
        except (json.JSONDecodeError, UnicodeDecodeError):
            payload = {}

        stress = payload.get("stress_level") if isinstance(payload, dict) else None
        print(f"predict stress={stress!r} raw={raw[:300]!r}", flush=True)

        if stress == 1.1:
            self._send(200, b'{"risk_level": ')
        elif stress == 2.2:
            self._send(200, json.dumps({"model_version": "1.0.0"}).encode("utf-8"))
        elif stress == 3.3:
            self._send(
                200,
                json.dumps(
                    {"risk_level": "Critical", "model_version": "1.0.0"}
                ).encode("utf-8"),
            )
        elif stress == 4.4:
            self._send(200, b"null")
        elif stress == 5.5:
            self._send(
                200,
                json.dumps({"risk_level": 123, "model_version": "1.0.0"}).encode(
                    "utf-8"
                ),
            )
        elif stress == 6.6:
            self._send(200, json.dumps({"risk_level": "Low"}).encode("utf-8"))
        elif stress == 7.7:
            self._send(
                503,
                b'{"error":"service_unavailable","detail":"stub unavailable"}',
            )
        elif stress == 8.8:
            time.sleep(3)
            self._send(
                200,
                json.dumps(
                    {"risk_level": "Low", "model_version": "1.0.0"}
                ).encode("utf-8"),
            )
        elif stress == 9.9:
            self.close_connection = True
            try:
                self.connection.close()
            except OSError:
                pass
        elif stress == 0.5:
            self._send(
                500,
                b'{"error":"internal_error","detail":"stub failure"}',
            )
        else:
            self._send(
                200,
                json.dumps(
                    {"risk_level": "Low", "model_version": "1.0.0"}
                ).encode("utf-8"),
            )


def main() -> None:
    parser = argparse.ArgumentParser(description="ReVive ML error-path stub")
    parser.add_argument("--host", default="127.0.0.1")
    parser.add_argument("--port", type=int, default=8001)
    args = parser.parse_args()

    server = ThreadingHTTPServer((args.host, args.port), Handler)
    print(f"ML error-path stub listening on http://{args.host}:{args.port}", flush=True)
    server.serve_forever()


if __name__ == "__main__":
    main()
