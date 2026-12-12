"""ReVive E2E Black-Box Test Harness.

Groups:
    baseline    ML, auth, profile, daily logs, alerts, dashboard, read-only SQL
    guidance    guidance contract, risk levels, category filtering, SQL comparison
    assessment  happy path, all risk levels, cooldown, validation, ML failures
    alerts      alert lifecycle, 168h/24h behavior, dashboard, isolation
    security    auth, JWT, validation, status and error consistency, isolation
    all         baseline + guidance + assessment + alerts + security

Usage (from the repository root):
    py -3.11 tests/api_e2e.py --group baseline
    py -3.11 tests/api_e2e.py --group guidance
    py -3.11 tests/api_e2e.py --group assessment \
        --error-base-url http://localhost:5106 --stub-url http://127.0.0.1:8001
    py -3.11 tests/api_e2e.py --group alerts
    py -3.11 tests/api_e2e.py --group security \
        --error-base-url http://localhost:5106 --stub-url http://127.0.0.1:8001
    py -3.11 tests/api_e2e.py --group all --verbose

No third-party Python packages are required. The harness uses only the
standard library. SQL verification is performed through the existing `sqlcmd`
CLI; if `sqlcmd` is unavailable the SQL checks are reported as SKIP (never
silently ignored).

Safety:
- Creates only new disposable users with an `e2e_` email prefix.
- Never updates or deletes existing users or their data.
- Never writes tokens or passwords to disk.
"""

from __future__ import annotations

import argparse
import base64
import hashlib
import hmac
import json
import os
import secrets
import subprocess
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
from datetime import datetime, timezone
from typing import Any


LOCALDB = r"(localdb)\MSSQLLocalDB"
DATABASE = "ReViveDB"

# Feature order must match the ML request contract exactly.
FEATURE_NAMES = [
    "stress_level",
    "anxiety_score",
    "depression_score",
    "exam_pressure",
    "study_hours_per_day",
    "sleep_hours",
    "social_support",
    "financial_stress",
    "family_expectation",
    "physical_activity",
]

# Verified against the live v1.0.0 model; tests still assert the returned level.
RISK_VECTORS: dict[str, list[float]] = {
    "Low": [1, 1, 1, 1, 5, 8, 9, 1, 1, 8],
    "Medium": [5, 5, 5, 5, 6, 7, 5, 5, 5, 3],
    "High": [10, 10, 10, 10, 9, 2, 1, 9, 10, 0],
}

RISK_COUNTS = {"Low": 3, "Medium": 3, "High": 4}


class SkipTest(Exception):
    """Raised by a test when the check cannot be executed safely."""


class Runner:
    def __init__(
        self,
        base_url: str,
        ml_url: str,
        verbose: bool,
        error_base_url: str | None = None,
        stub_url: str | None = None,
    ) -> None:
        self.base_url = base_url.rstrip("/")
        self.ml_url = ml_url.rstrip("/")
        self.error_base_url = (
            error_base_url.rstrip("/") if error_base_url else None
        )
        self.stub_url = stub_url.rstrip("/") if stub_url else None
        self.verbose = verbose
        self.passed = 0
        self.failed = 0
        self.skipped = 0
        self.created_emails: list[str] = []

    def info(self, message: str) -> None:
        if self.verbose:
            print(f"[INFO] {message}")

    def result(self, name: str, outcome: str, detail: str = "") -> None:
        suffix = f": {detail}" if detail else ""
        print(f"[{outcome}] {name}{suffix}")

    def test(self, name: str, func) -> None:
        try:
            func()
        except SkipTest as exc:
            self.skipped += 1
            self.result(name, "SKIP", str(exc))
        except AssertionError as exc:
            self.failed += 1
            self.result(name, "FAIL", str(exc))
        except Exception as exc:  # noqa: BLE001 - harness must continue
            self.failed += 1
            self.result(name, "ERROR", f"{type(exc).__name__}: {exc}")
        else:
            self.passed += 1
            self.result(name, "PASS")

    def skip(self, name: str, reason: str) -> None:
        raise SkipTest(reason)

    # ---- HTTP helpers -------------------------------------------------

    def _request(
        self,
        method: str,
        url: str,
        payload: dict[str, Any] | None = None,
        token: str | None = None,
    ) -> tuple[int, Any]:
        body = json.dumps(payload).encode("utf-8") if payload is not None else None
        return self._request_bytes(method, url, body, token)

    def _request_bytes(
        self,
        method: str,
        url: str,
        body: bytes | None,
        token: str | None = None,
    ) -> tuple[int, Any]:
        headers = {"Content-Type": "application/json"}
        if token:
            headers["Authorization"] = f"Bearer {token}"

        request = urllib.request.Request(
            url, data=body, headers=headers, method=method
        )

        try:
            with urllib.request.urlopen(request, timeout=20) as response:
                raw = response.read().decode("utf-8")
                return response.status, json.loads(raw) if raw else None
        except urllib.error.HTTPError as exc:
            raw = exc.read().decode("utf-8")
            try:
                parsed = json.loads(raw) if raw else None
            except json.JSONDecodeError:
                parsed = {"raw": raw}
            return exc.code, parsed

    def api(
        self,
        method: str,
        path: str,
        payload: dict[str, Any] | None = None,
        token: str | None = None,
    ) -> tuple[int, Any]:
        return self._request(method, f"{self.base_url}{path}", payload, token)

    def api_at(
        self,
        base_url: str,
        method: str,
        path: str,
        payload: dict[str, Any] | None = None,
        token: str | None = None,
    ) -> tuple[int, Any]:
        return self._request(method, f"{base_url.rstrip('/')}{path}", payload, token)

    def api_raw(
        self,
        method: str,
        path: str,
        body: str,
        token: str | None = None,
    ) -> tuple[int, Any]:
        return self._request_bytes(
            method, f"{self.base_url}{path}", body.encode("utf-8"), token
        )

    def api_raw_at(
        self,
        base_url: str,
        method: str,
        path: str,
        body: str,
        token: str | None = None,
    ) -> tuple[int, Any]:
        return self._request_bytes(
            method,
            f"{base_url.rstrip('/')}{path}",
            body.encode("utf-8"),
            token,
        )

    def api_full(
        self,
        method: str,
        path: str,
        payload: dict[str, Any] | None = None,
        token: str | None = None,
        headers: dict[str, str] | None = None,
    ) -> tuple[int, Any, dict[str, str]]:
        """Like api(), but also returns response headers."""
        body = json.dumps(payload).encode("utf-8") if payload is not None else None
        return self._request_full(method, f"{self.base_url}{path}", body, token, headers)

    def api_full_at(
        self,
        base_url: str,
        method: str,
        path: str,
        payload: dict[str, Any] | None = None,
        token: str | None = None,
        headers: dict[str, str] | None = None,
    ) -> tuple[int, Any, dict[str, str]]:
        """Like api_full(), but against another configured backend."""
        body = json.dumps(payload).encode("utf-8") if payload is not None else None
        return self._request_full(
            method, f"{base_url.rstrip('/')}{path}", body, token, headers
        )

    def api_raw_full(
        self,
        method: str,
        path: str,
        body: str,
        token: str | None = None,
        headers: dict[str, str] | None = None,
    ) -> tuple[int, Any, dict[str, str]]:
        """Send an exact body with optional header overrides."""
        return self._request_full(
            method, f"{self.base_url}{path}", body.encode("utf-8"), token, headers
        )

    def _request_full(
        self,
        method: str,
        url: str,
        body: bytes | None,
        token: str | None = None,
        headers: dict[str, str] | None = None,
    ) -> tuple[int, Any, dict[str, str]]:
        merged = {"Content-Type": "application/json"}
        if headers:
            merged.update(headers)
        if token:
            merged["Authorization"] = f"Bearer {token}"

        request = urllib.request.Request(
            url, data=body, headers=merged, method=method
        )

        try:
            with urllib.request.urlopen(request, timeout=20) as response:
                raw = response.read().decode("utf-8")
                return (
                    response.status,
                    json.loads(raw) if raw else None,
                    dict(response.headers),
                )
        except urllib.error.HTTPError as exc:
            raw = exc.read().decode("utf-8")
            try:
                parsed = json.loads(raw) if raw else None
            except json.JSONDecodeError:
                parsed = {"raw": raw}
            return exc.code, parsed, dict(exc.headers)

    def ml(
        self,
        method: str,
        path: str,
        payload: dict[str, Any] | None = None,
    ) -> tuple[int, Any]:
        return self._request(method, f"{self.ml_url}{path}", payload, None)

    def stub_get(self, path: str) -> tuple[int, Any]:
        if not self.stub_url:
            raise RuntimeError("stub URL is not configured")
        return self._request("GET", f"{self.stub_url}{path}")

    # ---- SQL verification (read-only) --------------------------------

    def sql_scalar(self, query: str) -> int:
        completed = subprocess.run(
            [
                "sqlcmd",
                "-S",
                LOCALDB,
                "-d",
                DATABASE,
                "-Q",
                f"SET NOCOUNT ON; {query}",
                "-h",
                "-1",
                "-W",
                "-b",
            ],
            capture_output=True,
            text=True,
            timeout=15,
            check=False,
        )
        if completed.returncode != 0:
            raise RuntimeError(completed.stderr.strip() or "sqlcmd failed")

        lines = [line.strip() for line in completed.stdout.splitlines() if line.strip()]
        if not lines:
            raise RuntimeError("sqlcmd returned no value")
        return int(lines[-1])

    def sql_rows(self, query: str) -> list[list[str]]:
        """Run a read-only query and return rows split on `|` (no header).

        sqlcmd's default variable-length display width is 256. Callers that
        compare long text should check the maximum length first, or rows could
        be silently clipped.
        """
        completed = subprocess.run(
            [
                "sqlcmd",
                "-S",
                LOCALDB,
                "-d",
                DATABASE,
                "-Q",
                f"SET NOCOUNT ON; {query}",
                "-h",
                "-1",
                "-W",
                "-s",
                "|",
                "-b",
            ],
            capture_output=True,
            text=True,
            timeout=15,
            check=False,
        )
        if completed.returncode != 0:
            raise RuntimeError(completed.stderr.strip() or "sqlcmd failed")

        lines = [line for line in completed.stdout.splitlines() if line.strip()]
        return [[cell.strip() for cell in line.split("|")] for line in lines]

    def sql_exec(self, query: str) -> None:
        """Run a scoped write used only for disposable E2E test rows."""
        completed = subprocess.run(
            [
                "sqlcmd",
                "-S",
                LOCALDB,
                "-d",
                DATABASE,
                "-Q",
                "SET ANSI_NULLS ON; SET ANSI_PADDING ON; SET ANSI_WARNINGS ON; "
                "SET ARITHABORT ON; SET CONCAT_NULL_YIELDS_NULL ON; "
                "SET QUOTED_IDENTIFIER ON; SET NUMERIC_ROUNDABORT OFF; "
                f"SET NOCOUNT ON; {query}",
                "-b",
            ],
            capture_output=True,
            text=True,
            timeout=15,
            check=False,
        )
        if completed.returncode != 0:
            raise RuntimeError(completed.stderr.strip() or "sqlcmd failed")


def unique_email(label: str) -> str:
    return f"e2e_{label}_{int(time.time())}_{secrets.token_hex(4)}@example.com"


def register_at(
    runner: Runner,
    base_url: str,
    email: str,
    *,
    full_name: str,
    gender: str = "male",
) -> dict:
    status, body = runner.api_at(
        base_url,
        "POST",
        "/api/auth/register",
        {
            "full_name": full_name,
            "email": email,
            "password": "Password123!",
            "age": 20,
            "gender": gender,
            "academic_year": 2,
            "time_zone": "UTC",
        },
    )
    assert status == 201, f"expected 201, got {status}: {body}"
    assert isinstance(body, dict) and body.get("token"), f"missing token: {body}"
    runner.created_emails.append(email)
    return body


def register(runner: Runner, email: str, *, full_name: str, gender: str = "male") -> dict:
    return register_at(
        runner, runner.base_url, email, full_name=full_name, gender=gender
    )


def assessment_payload(values: list[float]) -> dict[str, float]:
    assert len(values) == len(FEATURE_NAMES), "fixture must have 10 features"
    return dict(zip(FEATURE_NAMES, values))


def submit_assessment(
    runner: Runner,
    token: str,
    values: list[float],
    expected_level: str,
) -> dict:
    """Submit one assessment for a fresh user and assert the real model level."""
    payload = assessment_payload(values)
    status, body = runner.api("POST", "/api/assessments", payload, token=token)
    assert status == 200, f"expected 200, got {status}: {body}"
    assert body.get("model_version") == "1.0.0", f"bad version: {body}"
    # Fixtures are re-verified against the live model here; never assumed.
    assert body.get("risk_level") == expected_level, (
        f"fixture produced {body.get('risk_level')!r}, expected {expected_level!r}: {body}"
    )
    return body


def run_baseline(runner: Runner) -> None:
    # ---- ML service ---------------------------------------------------
    def ml_health() -> None:
        status, body = runner.ml("GET", "/health")
        assert status == 200, f"expected 200, got {status}: {body}"
        assert body["status"] == "ok", f"status not ok: {body}"
        model = body["model"]
        assert model["loaded"] is True, f"model not loaded: {model}"
        assert model["version"] == "1.0.0", f"unexpected model version: {model}"
        assert model["feature_count"] == 10, f"unexpected feature count: {model}"
        assert model["classes"] == ["Low", "Medium", "High"], f"classes: {model}"

    def ml_predict() -> None:
        status, body = runner.ml(
            "POST",
            "/predict",
            {
                "stress_level": 5.0,
                "anxiety_score": 5.0,
                "depression_score": 5.0,
                "exam_pressure": 5.0,
                "study_hours_per_day": 6.0,
                "sleep_hours": 7.0,
                "social_support": 5.0,
                "financial_stress": 5.0,
                "family_expectation": 5.0,
                "physical_activity": 3.0,
            },
        )
        assert status == 200, f"expected 200, got {status}: {body}"
        assert body["risk_level"] in ("Low", "Medium", "High"), f"bad risk: {body}"
        assert body["model_version"] == "1.0.0", f"bad version: {body}"

    def ml_rejects_missing_field() -> None:
        status, body = runner.ml(
            "POST",
            "/predict",
            {
                "stress_level": 5.0,
                "anxiety_score": 5.0,
                "depression_score": 5.0,
                "exam_pressure": 5.0,
                "study_hours_per_day": 6.0,
                "sleep_hours": 7.0,
                "social_support": 5.0,
                "financial_stress": 5.0,
                "family_expectation": 5.0,
            },
        )
        assert status == 422, f"expected 422, got {status}: {body}"

    def ml_rejects_extra_field() -> None:
        status, body = runner.ml(
            "POST",
            "/predict",
            {
                "stress_level": 5.0,
                "anxiety_score": 5.0,
                "depression_score": 5.0,
                "exam_pressure": 5.0,
                "study_hours_per_day": 6.0,
                "sleep_hours": 7.0,
                "social_support": 5.0,
                "financial_stress": 5.0,
                "family_expectation": 5.0,
                "physical_activity": 3.0,
                "unexpected": 1.0,
            },
        )
        assert status == 422, f"expected 422, got {status}: {body}"

    runner.test("ML-01 direct health check", ml_health)
    runner.test("ML-02 direct real prediction", ml_predict)
    runner.test("ML-03 rejects missing feature (422)", ml_rejects_missing_field)
    runner.test("ML-04 rejects extra feature (422)", ml_rejects_extra_field)

    # ---- Backend reachability ----------------------------------------
    def backend_reachable() -> None:
        status, body = runner.api("GET", "/api/Profile/me")
        assert status == 401, f"expected 401, got {status}: {body}"
        assert body.get("code") == "unauthorized", f"unexpected error body: {body}"

    runner.test("SYSTEM-01 backend reachable and secured", backend_reachable)

    # ---- Auth ---------------------------------------------------------
    email_a = unique_email("baseline_a")
    auth_a: dict[str, Any] = {}
    token_a: str = ""

    def auth_register() -> None:
        nonlocal auth_a, token_a
        auth_a = register(runner, email_a, full_name="E2E Baseline A")
        token_a = auth_a["token"]
        assert auth_a["user"]["email"] == email_a.lower(), "email mismatch"

    def auth_duplicate() -> None:
        status, body = runner.api(
            "POST",
            "/api/auth/register",
            {
                "full_name": "E2E Duplicate",
                "email": email_a,
                "password": "Password123!",
                "age": 21,
                "gender": "female",
                "academic_year": 1,
            },
        )
        assert status == 409, f"expected 409, got {status}: {body}"
        assert body.get("code") == "email_exists", f"unexpected body: {body}"

    def auth_invalid_registration() -> None:
        status, body = runner.api(
            "POST",
            "/api/auth/register",
            {
                "full_name": "A",
                "email": "not-an-email",
                "password": "short",
                "age": 10,
                "gender": "unknown",
                "academic_year": 9,
            },
        )
        assert status == 400, f"expected 400, got {status}: {body}"
        assert body.get("code") == "validation_error", f"unexpected body: {body}"

    def auth_login() -> None:
        status, body = runner.api(
            "POST",
            "/api/auth/login",
            {"email": email_a, "password": "Password123!"},
        )
        assert status == 200, f"expected 200, got {status}: {body}"
        assert body.get("token"), f"missing token: {body}"

    def auth_login_wrong_password() -> None:
        status, body = runner.api(
            "POST",
            "/api/auth/login",
            {"email": email_a, "password": "WrongPassword1"},
        )
        assert status == 401, f"expected 401, got {status}: {body}"
        assert body.get("code") == "invalid_credentials", f"unexpected body: {body}"

    runner.test("AUTH-01 register disposable user", auth_register)
    runner.test("AUTH-02 duplicate email rejected", auth_duplicate)
    runner.test("AUTH-03 invalid registration rejected", auth_invalid_registration)
    runner.test("AUTH-04 login succeeds", auth_login)
    runner.test("AUTH-05 wrong password rejected", auth_login_wrong_password)

    # ---- Profile ------------------------------------------------------
    def profile_get() -> None:
        status, body = runner.api("GET", "/api/Profile/me", token=token_a)
        assert status == 200, f"expected 200, got {status}: {body}"
        assert body["email"] == email_a.lower(), f"email mismatch: {body}"

    def profile_update() -> None:
        status, body = runner.api(
            "PUT",
            "/api/Profile/me",
            {
                "full_name": "E2E Baseline A Updated",
                "age": 22,
                "gender": "female",
                "academic_year": 3,
                "time_zone_id": "UTC",
            },
            token=token_a,
        )
        assert status == 200, f"expected 200, got {status}: {body}"
        assert body["full_name"] == "E2E Baseline A Updated", f"not persisted: {body}"
        assert body["academic_year"] == 3, f"not persisted: {body}"

    def profile_requires_auth() -> None:
        status, body = runner.api("GET", "/api/Profile/me")
        assert status == 401, f"expected 401, got {status}: {body}"

    runner.test("PROF-01 get own profile", profile_get)
    runner.test("PROF-02 update own profile", profile_update)
    runner.test("PROF-03 profile requires auth", profile_requires_auth)

    # ---- Daily logs ---------------------------------------------------
    log_a_id: str = ""

    def log_create() -> None:
        nonlocal log_a_id
        status, body = runner.api(
            "POST",
            "/api/logs",
            {
                "mood": 4,
                "sleep_hours": 7.5,
                "study_hours": 4.0,
                "stress_level": 4.0,
                "tasks_count": 3,
                "notes": "E2E baseline check-in.",
            },
            token=token_a,
        )
        assert status == 201, f"expected 201, got {status}: {body}"
        assert body["mood"] == 4, f"mood mismatch: {body}"
        log_a_id = body["id"]

    def log_same_day_upsert() -> None:
        status, body = runner.api(
            "POST",
            "/api/logs",
            {
                "mood": 5,
                "sleep_hours": 8.0,
                "study_hours": 3.0,
                "stress_level": 3.0,
                "tasks_count": 2,
                "notes": "E2E baseline updated check-in.",
            },
            token=token_a,
        )
        assert status == 200, f"expected 200, got {status}: {body}"
        assert body["id"] == log_a_id, "same-day upsert should reuse the row"
        assert body["mood"] == 5, f"not updated: {body}"

    def log_today() -> None:
        status, body = runner.api("GET", "/api/logs/today", token=token_a)
        assert status == 200, f"expected 200, got {status}: {body}"
        assert body["id"] == log_a_id, "today log mismatch"

    def log_list() -> None:
        status, body = runner.api("GET", "/api/logs", token=token_a)
        assert status == 200, f"expected 200, got {status}: {body}"
        assert isinstance(body, list) and any(item["id"] == log_a_id for item in body), (
            f"created log missing from list: {body}"
        )

    def log_validation() -> None:
        status, body = runner.api(
            "POST",
            "/api/logs",
            {"mood": 6, "sleep_hours": 7, "study_hours": 4, "stress_level": 4, "tasks_count": 1},
            token=token_a,
        )
        assert status == 400, f"expected 400, got {status}: {body}"
        assert body.get("code") == "validation_error", f"unexpected body: {body}"

    runner.test("LOG-01 create today's log", log_create)
    runner.test("LOG-02 same-day upsert", log_same_day_upsert)
    runner.test("LOG-03 get today's log", log_today)
    runner.test("LOG-04 list own logs", log_list)
    runner.test("LOG-05 mood validation", log_validation)

    # ---- Auth isolation ----------------------------------------------
    email_b = unique_email("baseline_b")
    auth_b: dict[str, Any] = {}
    token_b: str = ""

    def register_b() -> None:
        nonlocal auth_b, token_b
        auth_b = register(runner, email_b, full_name="E2E Baseline B", gender="female")
        token_b = auth_b["token"]

    def cross_user_log() -> None:
        status, body = runner.api("GET", f"/api/logs/{log_a_id}", token=token_b)
        assert status == 404, f"expected 404, got {status}: {body}"
        assert body.get("code") == "log_not_found", f"unexpected body: {body}"

    runner.test("AUTHZ-01 register second disposable user", register_b)
    runner.test("AUTHZ-02 cannot read another user's log", cross_user_log)

    # ---- Alerts lifecycle (daily_log) --------------------------------
    alert_b_id: str = ""

    def alert_lazy_create() -> None:
        nonlocal alert_b_id
        status, body = runner.api("GET", "/api/alerts", token=token_b)
        assert status == 200, f"expected 200, got {status}: {body}"
        active = [a for a in body if a["type"] == "daily_log" and a["resolved_at"] is None]
        assert len(active) == 1, f"expected one active daily_log alert: {body}"
        assert active[0]["is_read"] is False, f"expected unread: {active[0]}"
        alert_b_id = active[0]["id"]

    def alert_mark_read() -> None:
        status, body = runner.api(
            "PUT", f"/api/alerts/{alert_b_id}/read", token=token_b
        )
        assert status == 200, f"expected 200, got {status}: {body}"
        assert body["is_read"] is True and body["read_at"], f"not read: {body}"

    def alert_mark_read_idempotent() -> None:
        status, body = runner.api(
            "PUT", f"/api/alerts/{alert_b_id}/read", token=token_b
        )
        assert status == 200, f"expected 200, got {status}: {body}"
        assert body["is_read"] is True, f"not read: {body}"

    def alert_cross_user() -> None:
        status, body = runner.api(
            "PUT", f"/api/alerts/{alert_b_id}/read", token=token_a
        )
        assert status == 404, f"expected 404, got {status}: {body}"
        assert body.get("code") == "alert_not_found", f"unexpected body: {body}"

    runner.test("ALRT-01 lazy daily_log alert created", alert_lazy_create)
    runner.test("ALRT-02 mark alert read", alert_mark_read)
    runner.test("ALRT-03 mark read is idempotent", alert_mark_read_idempotent)
    runner.test("ALRT-04 cross-user alert read rejected", alert_cross_user)

    # ---- Alert resolution after a check-in ---------------------------
    def log_create_b() -> None:
        status, body = runner.api(
            "POST",
            "/api/logs",
            {
                "mood": 4,
                "sleep_hours": 7.0,
                "study_hours": 5.0,
                "stress_level": 4.0,
                "tasks_count": 2,
                "notes": "E2E baseline B check-in.",
            },
            token=token_b,
        )
        assert status == 201, f"expected 201, got {status}: {body}"

    def alert_resolved_by_log() -> None:
        status, body = runner.api("GET", "/api/alerts", token=token_b)
        assert status == 200, f"expected 200, got {status}: {body}"
        unresolved_daily = [
            a for a in body if a["type"] == "daily_log" and a["resolved_at"] is None
        ]
        assert unresolved_daily == [], f"daily_log alert should be resolved: {body}"

    def dashboard_after_log() -> None:
        status, body = runner.api("GET", "/api/dashboard", token=token_b)
        assert status == 200, f"expected 200, got {status}: {body}"
        assert body["last_checkin_date"] is not None, f"missing check-in: {body}"
        assert body["unread_alert_count"] == 0, f"unexpected unread count: {body}"
        assert body["active_alert"] is None, f"unexpected active alert: {body}"

    def log_create_b_and_check_resolution() -> None:
        log_create_b()
        alert_resolved_by_log()

    runner.test("ALRT-05 check-in resolves daily_log alert", log_create_b_and_check_resolution)
    runner.test("DASH-01 dashboard after check-in", dashboard_after_log)

    # ---- SQL read-only verification ----------------------------------
    def sql_verify() -> None:
        try:
            user_count = runner.sql_scalar(
                f"SELECT COUNT(*) FROM dbo.Users WHERE Email IN ('{email_a}', '{email_b}')"
            )
        except FileNotFoundError:
            runner.skip(
                "DB-01 read-only SQL verification",
                "sqlcmd not found in PATH; run these checks separately",
            )
            return
        except Exception as exc:  # noqa: BLE001
            raise AssertionError(f"sqlcmd verification failed: {exc}") from exc

        assert user_count == 2, f"expected 2 disposable users, got {user_count}"

        log_count = runner.sql_scalar(
            f"SELECT COUNT(*) FROM dbo.DailyLogs d JOIN dbo.Users u ON u.Id = d.UserId "
            f"WHERE u.Email IN ('{email_a}', '{email_b}')"
        )
        assert log_count == 2, f"expected 2 disposable logs, got {log_count}"

        alert_count = runner.sql_scalar(
            f"SELECT COUNT(*) FROM dbo.Alerts a JOIN dbo.Users u ON u.Id = a.UserId "
            f"WHERE u.Email IN ('{email_a}', '{email_b}')"
        )
        assert alert_count >= 1, f"expected at least 1 disposable alert, got {alert_count}"

    runner.test("DB-01 read-only SQL verification", sql_verify)


def run_guidance(runner: Runner) -> None:
    # ---- Unauthenticated and no-assessment behavior -------------------
    no_assessment_email = unique_email("guidance_none")
    no_assessment_auth = register(
        runner, no_assessment_email, full_name="E2E Guidance None", gender="female"
    )
    no_assessment_token = no_assessment_auth["token"]

    def guidance_before_assessment() -> None:
        status, body = runner.api("GET", "/api/guidance", token=no_assessment_token)
        assert status == 404, f"expected 404, got {status}: {body}"
        assert body.get("code") == "no_assessment", f"unexpected body: {body}"

    def guidance_requires_auth() -> None:
        status, body = runner.api("GET", "/api/guidance")
        assert status == 401, f"expected 401, got {status}: {body}"
        assert body.get("code") == "unauthorized", f"unexpected body: {body}"

    def guidance_rejects_tampered_token() -> None:
        status, body = runner.api(
            "GET", "/api/guidance", token=f"{no_assessment_token}tampered"
        )
        assert status == 401, f"expected 401, got {status}: {body}"

    runner.test(
        "GUID-01 guidance before assessment -> 404 no_assessment",
        guidance_before_assessment,
    )
    runner.test("GUID-02 guidance requires authentication", guidance_requires_auth)
    runner.test("GUID-03 tampered token rejected", guidance_rejects_tampered_token)

    # ---- One fresh disposable user per risk level --------------------
    contexts: dict[str, dict[str, Any]] = {}
    for level in ("Low", "Medium", "High"):
        email = unique_email(f"guidance_{level.lower()}")
        auth = register(
            runner, email, full_name=f"E2E Guidance {level}", gender="female"
        )
        token = auth["token"]
        assessment = submit_assessment(runner, token, RISK_VECTORS[level], level)
        contexts[level] = {"email": email, "token": token, "assessment": assessment}

    def guidance_matches_latest_assessment() -> None:
        for level, ctx in contexts.items():
            status, body = runner.api("GET", "/api/guidance", token=ctx["token"])
            assert status == 200, f"{level}: expected 200, got {status}: {body}"
            assert isinstance(body, list), f"{level}: expected a list: {body}"
            assert body, f"{level}: expected non-empty guidance"
            assert all(item["risk_level"] == level for item in body), (
                f"{level}: mixed risk levels: {body}"
            )
            assert len(body) == RISK_COUNTS[level], (
                f"{level}: expected {RISK_COUNTS[level]} rows, got {len(body)}"
            )

    def guidance_is_ordered() -> None:
        for level, ctx in contexts.items():
            status, body = runner.api("GET", "/api/guidance", token=ctx["token"])
            assert status == 200, f"{level}: expected 200, got {status}: {body}"
            keys = [(item["display_order"], item["id"]) for item in body]
            assert keys == sorted(keys), f"{level}: out of order: {keys}"

    def guidance_fields_are_valid() -> None:
        for level, ctx in contexts.items():
            status, body = runner.api("GET", "/api/guidance", token=ctx["token"])
            assert status == 200, f"{level}: expected 200, got {status}: {body}"
            for item in body:
                for field in (
                    "id",
                    "risk_level",
                    "category",
                    "title",
                    "content",
                    "display_order",
                ):
                    assert item.get(field) not in (None, ""), (
                        f"{level}: missing {field}: {item}"
                    )
                assert len(item["title"]) <= 100, f"{level}: title too long: {item}"
                assert len(item["content"]) <= 1000, f"{level}: content too long: {item}"
                assert len(item["category"]) <= 50, f"{level}: category too long: {item}"

    runner.test(
        "GUID-04 guidance matches latest assessment level",
        guidance_matches_latest_assessment,
    )
    runner.test("GUID-05 guidance ordering", guidance_is_ordered)
    runner.test("GUID-06 guidance field validity", guidance_fields_are_valid)

    # ---- Category filtering ------------------------------------------
    medium_token = contexts["Medium"]["token"]

    def guidance_category_case_insensitive() -> None:
        results: dict[str, Any] = {}
        for value in ("sleep", "Sleep", "  SLEEP  "):
            encoded = urllib.parse.quote(value, safe="")
            status, body = runner.api(
                "GET", f"/api/guidance?category={encoded}", token=medium_token
            )
            assert status == 200, f"{value!r}: expected 200, got {status}: {body}"
            results[value] = body

        baseline = results["sleep"]
        assert len(baseline) == 1, f"expected one sleep row: {baseline}"
        assert baseline[0]["category"] == "sleep", f"wrong category: {baseline}"
        assert results["Sleep"] == baseline, "case-insensitive filter differs"
        assert results["  SLEEP  "] == baseline, "trimmed filter differs"

    def guidance_unknown_category_empty() -> None:
        status, body = runner.api(
            "GET", "/api/guidance?category=not_a_real_category", token=medium_token
        )
        assert status == 200, f"expected 200, got {status}: {body}"
        assert body == [], f"expected empty list: {body}"

    def guidance_whitespace_category_unfiltered() -> None:
        status, body = runner.api(
            "GET", "/api/guidance?category=%20%20%20", token=medium_token
        )
        assert status == 200, f"expected 200, got {status}: {body}"
        assert len(body) == RISK_COUNTS["Medium"], (
            f"whitespace should not filter: {body}"
        )

    runner.test(
        "GUID-07 category filter is case-insensitive and trimmed",
        guidance_category_case_insensitive,
    )
    runner.test("GUID-08 unknown category returns empty", guidance_unknown_category_empty)
    runner.test(
        "GUID-09 whitespace-only category is unfiltered",
        guidance_whitespace_category_unfiltered,
    )

    # ---- High safety content and isolation ---------------------------
    def guidance_high_safety_row() -> None:
        status, body = runner.api(
            "GET", "/api/guidance", token=contexts["High"]["token"]
        )
        assert status == 200, f"expected 200, got {status}: {body}"
        safety = [item for item in body if item["category"] == "safety"]
        assert len(safety) == 1, f"expected one safety row: {body}"
        assert safety[0]["display_order"] == 0, f"safety not first: {safety[0]}"
        assert body[0]["category"] == "safety", f"safety not first in list: {body}"
        content = safety[0]["content"].lower()
        assert "not an emergency service" in content, (
            f"safety wording changed: {safety[0]}"
        )

    def guidance_isolated_by_user() -> None:
        status_a, low = runner.api(
            "GET", "/api/guidance", token=contexts["Low"]["token"]
        )
        status_b, high = runner.api(
            "GET", "/api/guidance", token=contexts["High"]["token"]
        )
        assert status_a == 200, f"low: expected 200, got {status_a}: {low}"
        assert status_b == 200, f"high: expected 200, got {status_b}: {high}"
        assert all(item["risk_level"] == "Low" for item in low), low
        assert all(item["risk_level"] == "High" for item in high), high
        assert low != high, "different risk levels should not return identical content"

    runner.test("GUID-10 High safety row first", guidance_high_safety_row)
    runner.test("GUID-11 guidance isolated per user", guidance_isolated_by_user)

    # ---- Database comparison -----------------------------------------
    def guidance_matches_database() -> None:
        try:
            max_len = runner.sql_scalar(
                "SELECT ISNULL(MAX(LEN(Content)), 0) FROM dbo.Guidance"
            )
        except FileNotFoundError:
            runner.skip(
                "GUID-12 guidance matches database",
                "sqlcmd not found in PATH; run the documented queries separately",
            )
            return
        except Exception as exc:  # noqa: BLE001
            raise AssertionError(f"sqlcmd verification failed: {exc}") from exc

        if max_len > 256:
            runner.skip(
                "GUID-12 guidance matches database",
                f"max content length {max_len} exceeds sqlcmd display width",
            )
            return

        for level, ctx in contexts.items():
            status, body = runner.api("GET", "/api/guidance", token=ctx["token"])
            assert status == 200, f"{level}: expected 200, got {status}: {body}"
            db_rows = runner.sql_rows(
                "SELECT RiskLevel, Category, Title, Content, DisplayOrder "
                f"FROM dbo.Guidance WHERE RiskLevel = '{level}' "
                "ORDER BY DisplayOrder, Id"
            )
            expected = [
                [
                    item["risk_level"],
                    item["category"],
                    item["title"],
                    item["content"],
                    str(item["display_order"]),
                ]
                for item in body
            ]
            assert db_rows == expected, (
                f"{level}: DB rows differ from endpoint: {db_rows} != {expected}"
            )

    runner.test("GUID-12 guidance matches database", guidance_matches_database)


def _parse_api_utc(value: str) -> datetime:
    return datetime.fromisoformat(value.replace("Z", "+00:00")).replace(tzinfo=None)


def _parse_db_utc(value: str) -> datetime:
    return datetime.fromisoformat(value.replace(" ", "T"))


def assessment_count(runner: Runner, email: str) -> int:
    return runner.sql_scalar(
        "SELECT COUNT(*) FROM dbo.Assessments a "
        "JOIN dbo.Users u ON u.Id = a.UserId "
        f"WHERE u.Email = '{email}'"
    )


def rewind_assessment(
    runner: Runner,
    assessment_id: str,
    user_id: str,
    *,
    minutes_offset: int,
) -> None:
    """Move one disposable assessment around the 168-hour boundary.

    Strictly scoped by both assessment id and owning user id. The LocalDate is
    also moved off today so the unique (UserId, LocalDate) index cannot block a
    legitimate post-boundary submission.
    """
    assert minutes_offset in (-1, 1), "only the two cooldown boundaries are used"

    runner.sql_exec(
        "UPDATE dbo.Assessments SET "
        f"CreatedAt = DATEADD(minute, {minutes_offset}, "
        "DATEADD(hour, -168, SYSUTCDATETIME())), "
        f"LocalDate = CAST(DATEADD(minute, {minutes_offset}, "
        "DATEADD(hour, -168, SYSUTCDATETIME())) AS date) "
        f"WHERE Id = '{assessment_id}' AND UserId = '{user_id}'"
    )

    where = f"WHERE Id = '{assessment_id}' AND UserId = '{user_id}'"
    if minutes_offset == 1:
        assert runner.sql_scalar(
            "SELECT COUNT(*) FROM dbo.Assessments "
            + where
            + " AND CreatedAt > DATEADD(hour, -168, SYSUTCDATETIME())"
            + " AND CreatedAt < DATEADD(hour, -167, SYSUTCDATETIME())"
            + " AND LocalDate <> CAST(SYSUTCDATETIME() AS date)"
        ) == 1, "scoped cooldown update did not apply as expected"
    else:
        assert runner.sql_scalar(
            "SELECT COUNT(*) FROM dbo.Assessments "
            + where
            + " AND CreatedAt < DATEADD(hour, -168, SYSUTCDATETIME())"
            + " AND LocalDate <> CAST(SYSUTCDATETIME() AS date)"
        ) == 1, "scoped cooldown update did not apply as expected"


def run_assessment(runner: Runner) -> None:
    # ---- Happy path and all three real risk levels -------------------
    contexts: dict[str, dict[str, Any]] = {}
    for level in ("Low", "Medium", "High"):
        email = unique_email(f"assessment_{level.lower()}")
        auth = register(
            runner, email, full_name=f"E2E Assessment {level}", gender="female"
        )
        payload = assessment_payload(RISK_VECTORS[level])
        status, body = runner.api(
            "POST", "/api/assessments", payload, token=auth["token"]
        )
        assert status == 200, f"{level}: expected 200, got {status}: {body}"
        contexts[level] = {
            "email": email,
            "token": auth["token"],
            "user_id": auth["user"]["id"],
            "payload": payload,
            "response": body,
        }

    def happy_path_response() -> None:
        body = contexts["Medium"]["response"]
        assert body.get("id"), f"missing id: {body}"
        assert body.get("risk_level") == "Medium", f"bad risk: {body}"
        assert body.get("model_version") == "1.0.0", f"bad version: {body}"
        assert body.get("local_date"), f"missing local_date: {body}"
        assert body.get("created_at"), f"missing created_at: {body}"

    runner.test("ASMT-01 happy path returns an assessment", happy_path_response)

    for case, level in (
        ("ASMT-02", "Low"),
        ("ASMT-03", "Medium"),
        ("ASMT-04", "High"),
    ):
        def check_level(level: str = level) -> None:
            body = contexts[level]["response"]
            assert body.get("risk_level") == level, f"{level}: {body}"
            assert body.get("model_version") == "1.0.0", f"{level}: {body}"

        runner.test(f"{case} real model returns {level}", check_level)

    # ---- Persistence and response consistency ------------------------
    def persisted_features() -> None:
        try:
            for level, ctx in contexts.items():
                rows = runner.sql_rows(
                    "SELECT StressLevel, AnxietyScore, DepressionScore, ExamPressure, "
                    "StudyHoursPerDay, SleepHours, SocialSupport, FinancialStress, "
                    "FamilyExpectation, PhysicalActivity, RiskLevel, ModelVersion, "
                    "LocalDate, CreatedAt FROM dbo.Assessments "
                    f"WHERE Id = '{ctx['response']['id']}'"
                )
                assert len(rows) == 1, f"{level}: expected one row: {rows}"
                row = rows[0]
                values = [float(cell) for cell in row[:10]]
                expected = [float(value) for value in RISK_VECTORS[level]]
                assert values == expected, (
                    f"{level}: stored features differ: {values} != {expected}"
                )
                assert row[10] == level, f"{level}: stored risk mismatch: {row[10]}"
                assert row[11] == "1.0.0", f"{level}: stored version: {row[11]}"
                assert row[12] == ctx["response"]["local_date"], (
                    f"{level}: stored local_date: {row[12]}"
                )
        except FileNotFoundError:
            raise SkipTest(
                "sqlcmd not found in PATH; run the documented SQL checks separately"
            ) from None
        except SkipTest:
            raise
        except Exception as exc:  # noqa: BLE001
            raise AssertionError(f"sqlcmd verification failed: {exc}") from exc

    def response_consistency() -> None:
        try:
            for level, ctx in contexts.items():
                rows = runner.sql_rows(
                    "SELECT RiskLevel, ModelVersion, LocalDate, CreatedAt "
                    "FROM dbo.Assessments "
                    f"WHERE Id = '{ctx['response']['id']}'"
                )
                assert len(rows) == 1, f"{level}: expected one row: {rows}"
                row = rows[0]
                body = ctx["response"]
                assert row[0] == body["risk_level"], f"{level}: risk mismatch"
                assert row[1] == body["model_version"], f"{level}: version mismatch"
                assert row[2] == body["local_date"], f"{level}: date mismatch"
                delta = abs(
                    (_parse_db_utc(row[3]) - _parse_api_utc(body["created_at"]))
                    .total_seconds()
                )
                assert delta < 1, f"{level}: created_at differs by {delta}s"
        except FileNotFoundError:
            raise SkipTest(
                "sqlcmd not found in PATH; run the documented SQL checks separately"
            ) from None
        except SkipTest:
            raise
        except Exception as exc:  # noqa: BLE001
            raise AssertionError(f"sqlcmd verification failed: {exc}") from exc

    runner.test("ASMT-05 assessment persistence and features", persisted_features)
    runner.test("ASMT-06 response matches persisted row", response_consistency)

    def assessment_requires_auth() -> None:
        status, body = runner.api(
            "POST",
            "/api/assessments",
            assessment_payload(RISK_VECTORS["Low"]),
        )
        assert status == 401, f"expected 401, got {status}: {body}"
        assert body.get("code") == "unauthorized", f"unexpected body: {body}"

    runner.test("ASMT-07 assessment requires authentication", assessment_requires_auth)

    # ---- Request validation (no ML call) -----------------------------
    validation_email = unique_email("assessment_validation")
    validation_auth = register(
        runner, validation_email, full_name="E2E Assessment Validation"
    )
    validation_token = validation_auth["token"]

    rejected_emails: list[str] = []

    def missing_required_fields() -> None:
        base = assessment_payload(RISK_VECTORS["Medium"])
        payloads: list[dict[str, Any]] = [{}]
        for feature in FEATURE_NAMES:
            payload = dict(base)
            payload.pop(feature)
            payloads.append(payload)

        for payload in payloads:
            status, body = runner.api(
                "POST", "/api/assessments", payload, token=validation_token
            )
            assert status == 400, f"expected 400, got {status}: {body}"
            assert body.get("code") == "validation_error", (
                f"unexpected body for {payload}: {body}"
            )

    def null_and_boolean_types_rejected() -> None:
        base = assessment_payload(RISK_VECTORS["Medium"])
        for tag, value in (("null", None), ("true", True), ("false", False)):
            email = unique_email(f"assessment_badtype_{tag}")
            auth = register(
                runner, email, full_name=f"E2E Assessment BadType {tag}"
            )
            payload = dict(base)
            payload["stress_level"] = value
            status, body = runner.api(
                "POST", "/api/assessments", payload, token=auth["token"]
            )
            assert status == 400, f"{tag}: expected 400, got {status}: {body}"
            assert body.get("code") == "validation_error", f"{tag}: {body}"
            rejected_emails.append(email)

    def numeric_string_coerced() -> None:
        # Finding: ASP.NET Core web JSON defaults read numbers from strings, so
        # "5" is accepted as 5.0. This records current behavior only; enforcing
        # strict numeric JSON needs an explicit contract decision.
        email = unique_email("assessment_numeric_string")
        auth = register(
            runner, email, full_name="E2E Assessment Numeric String"
        )
        payload = assessment_payload(RISK_VECTORS["Medium"])
        payload["stress_level"] = "5"
        status, body = runner.api(
            "POST", "/api/assessments", payload, token=auth["token"]
        )
        assert status == 200, f"observed behavior changed: {status}: {body}"
        assert body.get("model_version") == "1.0.0", f"{body}"

    def non_finite_values() -> None:
        base = assessment_payload(RISK_VECTORS["Medium"])
        for value in (float("nan"), float("inf"), float("-inf")):
            payload = dict(base)
            payload["stress_level"] = value
            raw = json.dumps(payload, allow_nan=True)
            status, body = runner.api_raw(
                "POST", "/api/assessments", raw, token=validation_token
            )
            assert status == 400, f"{value}: expected 400, got {status}: {body}"
            assert body.get("code") == "validation_error", f"{value}: {body}"

    def out_of_range() -> None:
        base = assessment_payload(RISK_VECTORS["Medium"])
        for value in (10.0001, -0.001):
            payload = dict(base)
            payload["stress_level"] = value
            status, body = runner.api(
                "POST", "/api/assessments", payload, token=validation_token
            )
            assert status == 400, f"{value}: expected 400, got {status}: {body}"
            assert body.get("code") == "validation_error", f"{value}: {body}"
            errors = body.get("errors", {})
            assert "stress_level" in errors, (
                f"{value}: expected snake_case error key: {body}"
            )

    runner.test("ASMT-08 missing required fields rejected", missing_required_fields)
    runner.test(
        "ASMT-09 null and boolean types rejected",
        null_and_boolean_types_rejected,
    )
    runner.test(
        "ASMT-09b numeric string coerced (documented finding)",
        numeric_string_coerced,
    )
    runner.test("ASMT-10 NaN/Infinity rejected", non_finite_values)
    runner.test("ASMT-11 out-of-range values rejected", out_of_range)

    def boundary_values_accepted() -> None:
        for tag, value in (("zero", 0.0), ("ten", 10.0)):
            email = unique_email(f"assessment_bound_{tag}")
            auth = register(
                runner, email, full_name=f"E2E Assessment Bound {tag}"
            )
            payload = {feature: value for feature in FEATURE_NAMES}
            status, body = runner.api(
                "POST", "/api/assessments", payload, token=auth["token"]
            )
            assert status == 200, f"{tag}: expected 200, got {status}: {body}"
            assert body.get("model_version") == "1.0.0", f"{tag}: {body}"

    runner.test("ASMT-12 exact 0 and 10 accepted", boundary_values_accepted)

    def extra_property_rejected() -> None:
        email = unique_email("assessment_extra")
        auth = register(runner, email, full_name="E2E Assessment Extra")
        payload = assessment_payload(RISK_VECTORS["Medium"])
        payload["unexpected"] = 1
        status, body = runner.api(
            "POST", "/api/assessments", payload, token=auth["token"]
        )
        assert status == 400, f"expected 400, got {status}: {body}"
        assert body.get("code") == "validation_error", f"unexpected: {body}"
        assert "unexpected" in body.get("errors", {}), f"missing 'unexpected' error key: {body}"
        try:
            assert assessment_count(runner, email) == 0, (
                f"rejected extra-property request persisted an assessment for {email}"
            )
        except FileNotFoundError:
            raise SkipTest(
                "sqlcmd not found in PATH; run the documented SQL checks separately"
            ) from None

    runner.test("ASMT-13 unknown extra property rejected", extra_property_rejected)

    def validation_does_not_call_ml() -> None:
        if not runner.error_base_url or not runner.stub_url:
            raise SkipTest(
                "requires --error-base-url and --stub-url (isolated error backend)"
            )

        email = unique_email("assessment_noml")
        auth = register_at(
            runner,
            runner.error_base_url,
            email,
            full_name="E2E Assessment NoML",
        )
        status, stats = runner.stub_get("/__stats")
        assert status == 200, f"stub stats: {status} {stats}"
        before = stats["predict_calls"]

        base = assessment_payload(RISK_VECTORS["Medium"])
        invalid: list[dict[str, Any]] = [{}]
        payload = dict(base)
        payload.pop("stress_level")
        invalid.append(payload)
        payload = dict(base)
        payload["stress_level"] = 10.0001
        invalid.append(payload)

        for payload in invalid:
            status, body = runner.api_at(
                runner.error_base_url,
                "POST",
                "/api/assessments",
                payload,
                token=auth["token"],
            )
            assert status == 400, f"expected 400, got {status}: {body}"
            assert body.get("code") == "validation_error", f"unexpected: {body}"

        status, stats = runner.stub_get("/__stats")
        assert status == 200, f"stub stats: {status} {stats}"
        assert stats["predict_calls"] == before, (
            f"invalid payload reached ML: {before} -> {stats['predict_calls']}"
        )

    runner.test(
        "ASMT-14 invalid input never reaches ML",
        validation_does_not_call_ml,
    )

    def validation_not_persisted() -> None:
        try:
            for email in [validation_email, *rejected_emails]:
                assert assessment_count(runner, email) == 0, (
                    f"validation failure persisted an assessment for {email}"
                )
        except FileNotFoundError:
            raise SkipTest(
                "sqlcmd not found in PATH; run the documented SQL checks separately"
            ) from None

    runner.test("ASMT-15 validation failures not persisted", validation_not_persisted)

    # ---- Cooldown -----------------------------------------------------
    def immediate_resubmission_blocked() -> None:
        ctx = contexts["Medium"]
        status, body = runner.api(
            "POST", "/api/assessments", ctx["payload"], token=ctx["token"]
        )
        assert status == 409, f"expected 409, got {status}: {body}"
        assert body.get("code") == "assessment_cooldown", f"unexpected: {body}"

    def immediate_resubmission_no_row() -> None:
        ctx = contexts["Medium"]
        try:
            assert assessment_count(runner, ctx["email"]) == 1, (
                "cooldown rejection must not add a row"
            )
        except FileNotFoundError:
            raise SkipTest(
                "sqlcmd not found in PATH; run the documented SQL checks separately"
            ) from None

    runner.test(
        "ASMT-16 immediate resubmission -> 409 cooldown",
        immediate_resubmission_blocked,
    )
    runner.test(
        "ASMT-17 cooldown rejection does not persist",
        immediate_resubmission_no_row,
    )

    def cooldown_boundary_active() -> None:
        email = unique_email("assessment_boundary_active")
        auth = register(
            runner, email, full_name="E2E Assessment Boundary Active"
        )
        user_id = auth["user"]["id"]
        payload = assessment_payload(RISK_VECTORS["Medium"])

        status, first = runner.api(
            "POST", "/api/assessments", payload, token=auth["token"]
        )
        assert status == 200, f"setup: expected 200, got {status}: {first}"

        try:
            rewind_assessment(
                runner, first["id"], user_id, minutes_offset=1
            )
        except FileNotFoundError:
            raise SkipTest(
                "sqlcmd not found in PATH; boundary test needs scoped SQL"
            ) from None

        status, body = runner.api(
            "POST", "/api/assessments", payload, token=auth["token"]
        )
        assert status == 409, f"expected 409 at 167h59m, got {status}: {body}"
        assert body.get("code") == "assessment_cooldown", f"unexpected: {body}"

    def cooldown_boundary_expired() -> None:
        email = unique_email("assessment_boundary_expired")
        auth = register(
            runner, email, full_name="E2E Assessment Boundary Expired"
        )
        user_id = auth["user"]["id"]
        payload = assessment_payload(RISK_VECTORS["Medium"])

        status, first = runner.api(
            "POST", "/api/assessments", payload, token=auth["token"]
        )
        assert status == 200, f"setup: expected 200, got {status}: {first}"

        try:
            rewind_assessment(
                runner, first["id"], user_id, minutes_offset=-1
            )
        except FileNotFoundError:
            raise SkipTest(
                "sqlcmd not found in PATH; boundary test needs scoped SQL"
            ) from None

        status, second = runner.api(
            "POST", "/api/assessments", payload, token=auth["token"]
        )
        assert status == 200, f"expected 200 at 168h+1m, got {status}: {second}"
        assert second.get("id") != first.get("id"), "expected a new assessment row"
        assert second.get("model_version") == "1.0.0", f"{second}"

        try:
            assert assessment_count(runner, email) == 2, (
                "expired cooldown should persist a second row"
            )
        except FileNotFoundError:
            raise SkipTest(
                "sqlcmd not found in PATH; run the documented SQL checks separately"
            ) from None

    runner.test(
        "ASMT-18 cooldown active at 167h59m",
        cooldown_boundary_active,
    )
    runner.test(
        "ASMT-19 cooldown expired at 168h+1m",
        cooldown_boundary_expired,
    )

    # ---- ML failure mapping (isolated error backend only) ------------
    error_emails: list[str] = []

    def ml_error_case(
        name: str,
        mode: float,
        expected_status: int,
        expected_code: str,
    ) -> None:
        if not runner.error_base_url:
            raise SkipTest("requires --error-base-url (isolated error backend)")

        email = unique_email(f"assessment_ml_{name}")
        auth = register_at(
            runner,
            runner.error_base_url,
            email,
            full_name=f"E2E Assessment ML {name}",
        )
        payload = assessment_payload(RISK_VECTORS["Medium"])
        payload["stress_level"] = mode

        status, body = runner.api_at(
            runner.error_base_url,
            "POST",
            "/api/assessments",
            payload,
            token=auth["token"],
        )
        assert status == expected_status, (
            f"{name}: expected {expected_status}, got {status}: {body}"
        )
        assert body.get("code") == expected_code, (
            f"{name}: expected {expected_code}, got {body}"
        )
        error_emails.append(email)

    runner.test(
        "ASMT-20 malformed ML JSON -> 502 invalid_ml_response",
        lambda: ml_error_case("malformed", 1.1, 502, "invalid_ml_response"),
    )
    runner.test(
        "ASMT-21 missing risk_level -> 502 invalid_ml_response",
        lambda: ml_error_case("missing_risk", 2.2, 502, "invalid_ml_response"),
    )
    runner.test(
        "ASMT-22 invalid risk_level -> 502 invalid_ml_response",
        lambda: ml_error_case("invalid_risk", 3.3, 502, "invalid_ml_response"),
    )
    runner.test(
        "ASMT-23 null ML body -> 502 invalid_ml_response",
        lambda: ml_error_case("null_body", 4.4, 502, "invalid_ml_response"),
    )
    runner.test(
        "ASMT-24 wrong ML type -> 502 invalid_ml_response",
        lambda: ml_error_case("wrong_type", 5.5, 502, "invalid_ml_response"),
    )
    runner.test(
        "ASMT-25 missing model_version -> 502 invalid_ml_response",
        lambda: ml_error_case("missing_version", 6.6, 502, "invalid_ml_response"),
    )
    runner.test(
        "ASMT-26 ML HTTP 503 -> 503 ml_service_unavailable",
        lambda: ml_error_case("http_503", 7.7, 503, "ml_service_unavailable"),
    )
    runner.test(
        "ASMT-27 ML timeout -> 503 ml_service_timeout",
        lambda: ml_error_case("timeout", 8.8, 503, "ml_service_timeout"),
    )
    runner.test(
        "ASMT-28 ML connection failure -> 503 ml_service_unavailable",
        lambda: ml_error_case("connection", 9.9, 503, "ml_service_unavailable"),
    )
    runner.test(
        "ASMT-30 ML HTTP 500 -> 502 ml_service_error",
        lambda: ml_error_case("http_500", 0.5, 502, "ml_service_error"),
    )

    def ml_errors_not_persisted() -> None:
        if not error_emails:
            raise SkipTest("no ML error cases ran")
        try:
            for email in error_emails:
                assert assessment_count(runner, email) == 0, (
                    f"ML failure persisted an assessment for {email}"
                )
        except FileNotFoundError:
            raise SkipTest(
                "sqlcmd not found in PATH; run the documented SQL checks separately"
            ) from None

    runner.test(
        "ASMT-29 ML failures do not persist assessments",
        ml_errors_not_persisted,
    )


def sql_required(call, *args, **kwargs):
    """Run a SQL helper, turning a missing sqlcmd into a reported SKIP."""
    try:
        return call(*args, **kwargs)
    except FileNotFoundError:
        raise SkipTest(
            "sqlcmd not found in PATH; run the documented SQL checks separately"
        ) from None


def sql_is_null(cell: str) -> bool:
    """sqlcmd renders NULL as the literal text NULL in unaligned output."""
    return cell in ("", "NULL")


def alert_sql_row(runner: Runner, alert_id: str, user_id: str) -> list[str]:
    rows = sql_required(
        runner.sql_rows,
        "SELECT Type, IsRead, ReadAt, ResolvedAt, CreatedAt "
        "FROM dbo.Alerts "
        f"WHERE Id = '{alert_id}' AND UserId = '{user_id}'",
    )
    assert len(rows) == 1, f"expected one alert row for {alert_id}: {rows}"
    return rows[0]


def alert_sql_count(
    runner: Runner,
    user_id: str,
    *,
    type_name: str | None = None,
    unresolved: bool | None = None,
    read: bool | None = None,
) -> int:
    query = f"SELECT COUNT(*) FROM dbo.Alerts WHERE UserId = '{user_id}'"
    if type_name is not None:
        query += f" AND Type = '{type_name}'"
    if unresolved is not None:
        query += " AND ResolvedAt IS " + ("NULL" if unresolved else "NOT NULL")
    if read is not None:
        query += " AND IsRead = " + ("1" if read else "0")
    return sql_required(runner.sql_scalar, query)


def set_assessment_age(
    runner: Runner,
    assessment_id: str,
    user_id: str,
    *,
    age_minutes: int,
) -> str:
    """Move one disposable assessment to a chosen age, scoped by id and owner.

    LocalDate moves with CreatedAt so the unique (UserId, LocalDate) index stays
    free for a later assessment submitted by the same disposable user.
    """
    sql_required(
        runner.sql_exec,
        "UPDATE dbo.Assessments SET "
        f"CreatedAt = DATEADD(minute, -{age_minutes}, SYSUTCDATETIME()), "
        "LocalDate = CAST(DATEADD(minute, "
        f"-{age_minutes}, SYSUTCDATETIME()) AS date) "
        f"WHERE Id = '{assessment_id}' AND UserId = '{user_id}'",
    )

    rows = sql_required(
        runner.sql_rows,
        "SELECT CreatedAt, LocalDate, "
        "DATEDIFF(MINUTE, CreatedAt, SYSUTCDATETIME()), "
        "CASE WHEN LocalDate = CAST(SYSUTCDATETIME() AS date) THEN 1 ELSE 0 END "
        "FROM dbo.Assessments "
        f"WHERE Id = '{assessment_id}' AND UserId = '{user_id}'",
    )
    assert len(rows) == 1, "scoped assessment update matched more than one row"
    observed = int(rows[0][2])
    assert abs(observed - age_minutes) <= 1, (
        f"assessment age {observed}m does not match {age_minutes}m"
    )
    assert rows[0][3] == "0", "backdated assessment LocalDate is still today"
    return rows[0][0]


def set_alert_read_age(
    runner: Runner,
    alert_id: str,
    user_id: str,
    *,
    age_minutes: int,
) -> None:
    """Backdate one disposable alert's ReadAt (IsRead stays true)."""
    sql_required(
        runner.sql_exec,
        "UPDATE dbo.Alerts SET "
        f"ReadAt = DATEADD(minute, -{age_minutes}, SYSUTCDATETIME()) "
        f"WHERE Id = '{alert_id}' AND UserId = '{user_id}' AND IsRead = 1",
    )
    row = alert_sql_row(runner, alert_id, user_id)
    assert row[1] == "1" and row[2], "scoped ReadAt update did not apply"


def set_alert_created_age(
    runner: Runner,
    alert_id: str,
    user_id: str,
    *,
    age_minutes: int,
) -> None:
    """Move a read daily_log alert to a previous local day (same row, scoped)."""
    sql_required(
        runner.sql_exec,
        "UPDATE dbo.Alerts SET "
        f"CreatedAt = DATEADD(minute, -{age_minutes}, SYSUTCDATETIME()), "
        f"ReadAt = DATEADD(minute, -{age_minutes}, SYSUTCDATETIME()) "
        f"WHERE Id = '{alert_id}' AND UserId = '{user_id}' AND IsRead = 1",
    )
    row = alert_sql_row(runner, alert_id, user_id)
    assert row[1] == "1" and row[2] and row[4], (
        "scoped alert timestamp update did not apply"
    )
    assert row[0] == "daily_log", f"unexpected alert type: {row}"


def create_today_log(runner: Runner, token: str, *, notes: str) -> dict:
    status, body = runner.api(
        "POST",
        "/api/logs",
        {
            "mood": 4,
            "sleep_hours": 7.0,
            "study_hours": 5.0,
            "stress_level": 4.0,
            "tasks_count": 2,
            "notes": notes,
        },
        token=token,
    )
    assert status == 201, f"expected 201, got {status}: {body}"
    return body


def get_alerts(runner: Runner, token: str) -> list[dict[str, Any]]:
    status, body = runner.api("GET", "/api/alerts", token=token)
    assert status == 200, f"expected 200, got {status}: {body}"
    assert isinstance(body, list), f"expected an alert list: {body}"
    return body


def active_alerts(
    alerts: list[dict[str, Any]], type_name: str | None = None
) -> list[dict[str, Any]]:
    return [
        alert
        for alert in alerts
        if alert["resolved_at"] is None
        and (type_name is None or alert["type"] == type_name)
    ]


def unread_alerts(alerts: list[dict[str, Any]]) -> list[dict[str, Any]]:
    return [
        alert
        for alert in alerts
        if alert["resolved_at"] is None and not alert["is_read"]
    ]


def run_alerts(runner: Runner) -> None:
    # ---- daily_log alert lifecycle after an assessment -----------------
    email_a = unique_email("alerts_a")
    auth_a = register(runner, email_a, full_name="E2E Alerts A")
    token_a = auth_a["token"]
    user_a = auth_a["user"]["id"]
    assessment_a = submit_assessment(runner, token_a, RISK_VECTORS["Low"], "Low")
    state: dict[str, Any] = {}

    def daily_log_created_after_assessment() -> None:
        assert alert_sql_count(runner, user_a) == 0, (
            "assessment submission should not create alerts directly (lazy evaluation)"
        )
        alerts = get_alerts(runner, token_a)
        assert len(alerts) == 1, f"expected exactly one alert: {alerts}"
        alert = alerts[0]
        assert alert["type"] == "daily_log", f"unexpected alert: {alert}"
        assert alert["resolved_at"] is None, f"alert should be active: {alert}"
        assert alert["is_read"] is False and alert["read_at"] is None, (
            f"alert should be unread: {alert}"
        )
        assert alert["message"] == "You haven't logged today's check-in yet.", (
            f"unexpected message: {alert}"
        )
        assert all(a["type"] != "re_assessment" for a in alerts), (
            f"fresh assessment must not raise re_assessment: {alerts}"
        )
        age = (
            datetime.utcnow() - _parse_api_utc(alert["created_at"])
        ).total_seconds()
        assert 0 <= age < 60, f"unexpected created_at: {alert}"

        row = alert_sql_row(runner, alert["id"], user_a)
        assert row[0] == "daily_log", f"stored type mismatch: {row}"
        assert row[1] == "0" and sql_is_null(row[2]) and sql_is_null(row[3]), (
            f"stored alert should be unread and unresolved: {row}"
        )
        state["a_alert"] = alert

    def repeated_reads_do_not_duplicate() -> None:
        first = get_alerts(runner, token_a)
        second = get_alerts(runner, token_a)
        expected = [state["a_alert"]["id"]]
        assert [a["id"] for a in first] == expected, f"unexpected alerts: {first}"
        assert [a["id"] for a in second] == expected, f"unexpected alerts: {second}"
        assert alert_sql_count(runner, user_a) == 1, "duplicate alert rows created"

    def mark_daily_log_read() -> None:
        status, body = runner.api(
            "PUT",
            f"/api/alerts/{state['a_alert']['id']}/read",
            token=token_a,
        )
        assert status == 200, f"expected 200, got {status}: {body}"
        assert body["is_read"] is True and body["read_at"], f"not read: {body}"
        state["a_read_at"] = body["read_at"]

        row = alert_sql_row(runner, state["a_alert"]["id"], user_a)
        assert row[1] == "1" and row[2], f"read state not persisted: {row}"
        delta = abs(
            (_parse_db_utc(row[2]) - _parse_api_utc(body["read_at"])).total_seconds()
        )
        assert delta < 1, f"stored ReadAt differs by {delta}s from response"

    def mark_read_idempotent() -> None:
        before = alert_sql_row(runner, state["a_alert"]["id"], user_a)[2]
        status, body = runner.api(
            "PUT",
            f"/api/alerts/{state['a_alert']['id']}/read",
            token=token_a,
        )
        assert status == 200, f"expected 200, got {status}: {body}"
        assert body["is_read"] is True, f"alert is not read: {body}"
        delta = abs(
            (
                _parse_api_utc(body["read_at"])
                - _parse_api_utc(state["a_read_at"])
            ).total_seconds()
        )
        assert delta < 1, "second mark-read changed ReadAt"
        after = alert_sql_row(runner, state["a_alert"]["id"], user_a)[2]
        assert after == before, "idempotent mark-read rewrote the stored ReadAt"

    def read_alert_quiet_within_24h() -> None:
        alerts = get_alerts(runner, token_a)
        active = active_alerts(alerts, "daily_log")
        assert len(active) == 1, f"expected one active daily_log alert: {alerts}"
        alert = active[0]
        assert alert["id"] == state["a_alert"]["id"], "active alert changed"
        assert alert["is_read"] is True and alert["read_at"], (
            f"alert should stay read: {alert}"
        )
        assert alert["resolved_at"] is None, (
            f"condition is still active, alert should stay unresolved: {alert}"
        )
        assert unread_alerts(alerts) == [], "no unread alert expected before 24h"
        assert alert_sql_count(runner, user_a) == 1, "unexpected extra alert row"

    def checkin_resolves_daily_log_alert() -> None:
        state["a_log"] = create_today_log(
            runner, token_a, notes="E2E alerts A check-in."
        )
        alerts = get_alerts(runner, token_a)
        target = [a for a in alerts if a["id"] == state["a_alert"]["id"]]
        assert len(target) == 1, f"alert disappeared instead of resolving: {alerts}"
        assert target[0]["resolved_at"], "check-in did not resolve the daily_log alert"
        assert active_alerts(alerts, "daily_log") == [], (
            f"no active daily_log alert expected after check-in: {alerts}"
        )

        row = alert_sql_row(runner, state["a_alert"]["id"], user_a)
        assert row[3], f"ResolvedAt not persisted: {row}"
        assert alert_sql_count(runner, user_a, unresolved=True) == 0, (
            "resolved alert still counted as unresolved"
        )

    def dashboard_matches_assessment_log_alerts() -> None:
        status, dash = runner.api("GET", "/api/dashboard", token=token_a)
        assert status == 200, f"expected 200, got {status}: {dash}"
        assert dash["latest_level"] == "Low", f"unexpected level: {dash}"
        delta = abs(
            (
                _parse_api_utc(dash["last_assessment_date"])
                - _parse_api_utc(assessment_a["created_at"])
            ).total_seconds()
        )
        assert delta < 1, f"last_assessment_date differs by {delta}s: {dash}"
        assert dash["last_checkin_date"] == state["a_log"]["local_date"], (
            f"last_checkin_date mismatch: {dash}"
        )
        assert dash["unread_alert_count"] == 0, f"unexpected unread count: {dash}"
        assert dash["active_alert"] is None, f"unexpected active alert: {dash}"
        assert alert_sql_count(
            runner, user_a, unresolved=True, read=False
        ) == 0, "dashboard unread count disagrees with the database"

    runner.test(
        "ALRT-06 daily_log alert created after assessment",
        daily_log_created_after_assessment,
    )
    runner.test(
        "ALRT-07 repeated alert reads do not duplicate",
        repeated_reads_do_not_duplicate,
    )
    runner.test("ALRT-08 mark daily_log alert read", mark_daily_log_read)
    runner.test("ALRT-09 mark read is idempotent", mark_read_idempotent)
    runner.test(
        "ALRT-10 read alert is quiet within 24h",
        read_alert_quiet_within_24h,
    )
    runner.test(
        "ALRT-11 check-in resolves daily_log alert",
        checkin_resolves_daily_log_alert,
    )
    runner.test(
        "DASH-02 dashboard matches assessment, log, alerts",
        dashboard_matches_assessment_log_alerts,
    )

    # ---- 168-hour re-assessment alert behavior -------------------------
    email_b = unique_email("alerts_b")
    auth_b = register(runner, email_b, full_name="E2E Alerts B", gender="female")
    token_b = auth_b["token"]
    user_b = auth_b["user"]["id"]
    assessment_b = submit_assessment(runner, token_b, RISK_VECTORS["Medium"], "Medium")
    log_b = create_today_log(runner, token_b, notes="E2E alerts B check-in.")

    def no_reassessment_before_168h() -> None:
        assert get_alerts(runner, token_b) == [], (
            "fresh assessment plus today's check-in must not raise alerts"
        )
        assert alert_sql_count(runner, user_b) == 0, "unexpected alert row"

        set_assessment_age(
            runner,
            assessment_b["id"],
            user_b,
            age_minutes=168 * 60 - 1,
        )
        alerts = get_alerts(runner, token_b)
        assert active_alerts(alerts, "re_assessment") == [], (
            f"re_assessment raised before the 168-hour boundary: {alerts}"
        )
        assert alert_sql_count(runner, user_b) == 0, "alert created too early"

    def reassessment_alert_after_168h() -> None:
        state["b_assessment_created"] = set_assessment_age(
            runner,
            assessment_b["id"],
            user_b,
            age_minutes=168 * 60 + 1,
        )
        alerts = get_alerts(runner, token_b)
        assert len(alerts) == 1, f"expected one alert: {alerts}"
        alert = alerts[0]
        assert alert["type"] == "re_assessment", f"unexpected alert: {alert}"
        assert alert["resolved_at"] is None, f"alert should be active: {alert}"
        assert alert["is_read"] is False and alert["read_at"] is None, (
            f"alert should be unread: {alert}"
        )
        assert alert["message"] == (
            "Your re-assessment is due. Please complete a new assessment when you can."
        ), f"unexpected message: {alert}"

        row = alert_sql_row(runner, alert["id"], user_b)
        assert row[0] == "re_assessment" and row[1] == "0", f"stored row: {row}"
        assert sql_is_null(row[2]) and sql_is_null(row[3]), (
            f"stored row should be active: {row}"
        )
        state["b_alert"] = alert
        state["b_alert_created"] = alert["created_at"]

    def reassessment_dedup() -> None:
        ids = []
        for _ in range(3):
            unresolved = active_alerts(get_alerts(runner, token_b), "re_assessment")
            assert len(unresolved) == 1, f"expected one active alert: {unresolved}"
            ids.append(unresolved[0]["id"])
        assert len(set(ids)) == 1, f"multiple active alert ids: {ids}"
        assert ids[0] == state["b_alert"]["id"], "active alert id changed"
        assert alert_sql_count(runner, user_b) == 1, "duplicate alert rows created"
        assert alert_sql_count(runner, user_b, unresolved=True) == 1, (
            "expected exactly one unresolved alert"
        )

    def dashboard_active_reassessment() -> None:
        status, dash = runner.api("GET", "/api/dashboard", token=token_b)
        assert status == 200, f"expected 200, got {status}: {dash}"
        assert dash["latest_level"] == "Medium", f"unexpected level: {dash}"
        delta = abs(
            (
                _parse_api_utc(dash["last_assessment_date"])
                - _parse_db_utc(state["b_assessment_created"])
            ).total_seconds()
        )
        assert delta < 1, f"last_assessment_date differs by {delta}s: {dash}"
        assert dash["last_checkin_date"] == log_b["local_date"], (
            f"last_checkin_date mismatch: {dash}"
        )
        assert dash["unread_alert_count"] == 1, f"unexpected unread count: {dash}"
        active = dash["active_alert"]
        assert active is not None, f"expected an active alert: {dash}"
        assert active["id"] == state["b_alert"]["id"], "active alert id mismatch"
        assert active["type"] == "re_assessment", f"unexpected type: {active}"
        assert active["is_read"] is False, f"active alert should be unread: {active}"
        assert alert_sql_count(
            runner, user_b, unresolved=True, read=False
        ) == 1, "dashboard unread count disagrees with the database"

    def mark_reassessment_read() -> None:
        status, body = runner.api(
            "PUT",
            f"/api/alerts/{state['b_alert']['id']}/read",
            token=token_b,
        )
        assert status == 200, f"expected 200, got {status}: {body}"
        assert body["is_read"] is True and body["read_at"], f"not read: {body}"
        state["b_read_at"] = body["read_at"]
        state["b_read_at_db"] = alert_sql_row(
            runner, state["b_alert"]["id"], user_b
        )[2]
        assert state["b_read_at_db"], "ReadAt not persisted"

    def mark_reassessment_read_idempotent() -> None:
        status, body = runner.api(
            "PUT",
            f"/api/alerts/{state['b_alert']['id']}/read",
            token=token_b,
        )
        assert status == 200, f"expected 200, got {status}: {body}"
        assert body["is_read"] is True, f"alert is not read: {body}"
        delta = abs(
            (
                _parse_api_utc(body["read_at"])
                - _parse_api_utc(state["b_read_at"])
            ).total_seconds()
        )
        assert delta < 1, "second mark-read changed ReadAt"
        after = alert_sql_row(runner, state["b_alert"]["id"], user_b)[2]
        assert after == state["b_read_at_db"], "stored ReadAt was rewritten"

    def read_reassessment_quiet_within_24h() -> None:
        alerts = get_alerts(runner, token_b)
        active = active_alerts(alerts, "re_assessment")
        assert len(active) == 1, f"expected one active re_assessment alert: {alerts}"
        alert = active[0]
        assert alert["id"] == state["b_alert"]["id"], "active alert changed"
        assert alert["is_read"] is True and alert["read_at"], (
            f"alert should stay read: {alert}"
        )
        assert alert["resolved_at"] is None, (
            f"re-assessment is still due, alert should stay unresolved: {alert}"
        )
        assert unread_alerts(alerts) == [], "no unread alert expected before 24h"
        assert alert_sql_count(runner, user_b) == 1, "unexpected extra alert row"

    def repeat_after_24h_reuses_alert() -> None:
        set_alert_read_age(
            runner,
            state["b_alert"]["id"],
            user_b,
            age_minutes=24 * 60 + 1,
        )
        alerts = get_alerts(runner, token_b)
        active = active_alerts(alerts, "re_assessment")
        assert len(active) == 1, f"expected one repeat alert: {alerts}"
        alert = active[0]
        assert alert["id"] == state["b_alert"]["id"], "repeat created a new row"
        assert alert["is_read"] is False and alert["read_at"] is None, (
            f"repeat should reset read state: {alert}"
        )
        assert alert["resolved_at"] is None, f"repeat should stay active: {alert}"
        assert alert["created_at"] == state["b_alert_created"], (
            "repeat should reuse the original CreatedAt"
        )

        row = alert_sql_row(runner, state["b_alert"]["id"], user_b)
        assert row[1] == "0" and sql_is_null(row[2]), f"repeat not persisted: {row}"
        assert alert_sql_count(runner, user_b) == 1, "repeat created a duplicate row"

    def cross_user_isolation() -> None:
        a_alerts = get_alerts(runner, token_a)
        b_id = state["b_alert"]["id"]
        a_ids = {alert["id"] for alert in a_alerts}
        assert b_id not in a_ids, "another user's alert leaked into the list"
        assert a_ids == {state["a_alert"]["id"]}, f"unexpected alerts for A: {a_alerts}"

        status, body = runner.api(
            "PUT", f"/api/alerts/{b_id}/read", token=token_a
        )
        assert status == 404, f"expected 404, got {status}: {body}"
        assert body.get("code") == "alert_not_found", f"unexpected body: {body}"

        b_alerts = get_alerts(runner, token_b)
        assert {alert["id"] for alert in b_alerts} == {b_id}, (
            f"unexpected alerts for B: {b_alerts}"
        )
        assert not ({alert["id"] for alert in b_alerts} & a_ids), (
            "alert lists are not isolated"
        )

        row = alert_sql_row(runner, b_id, user_b)
        assert row[1] == "0" and sql_is_null(row[2]), (
            f"cross-user mark-read changed the alert: {row}"
        )

    def new_assessment_resolves_reassessment() -> None:
        new_assessment = submit_assessment(
            runner, token_b, RISK_VECTORS["Low"], "Low"
        )
        alerts = get_alerts(runner, token_b)
        target = [a for a in alerts if a["id"] == state["b_alert"]["id"]]
        assert len(target) == 1, f"alert disappeared instead of resolving: {alerts}"
        assert target[0]["resolved_at"], (
            "new assessment did not resolve the re_assessment alert"
        )
        assert active_alerts(alerts, "re_assessment") == [], (
            f"no active re_assessment alert expected: {alerts}"
        )
        assert unread_alerts(alerts) == [], f"unexpected unread alerts: {alerts}"

        row = alert_sql_row(runner, state["b_alert"]["id"], user_b)
        assert row[3], f"ResolvedAt not persisted: {row}"

        status, dash = runner.api("GET", "/api/dashboard", token=token_b)
        assert status == 200, f"expected 200, got {status}: {dash}"
        assert dash["latest_level"] == "Low", f"unexpected level: {dash}"
        delta = abs(
            (
                _parse_api_utc(dash["last_assessment_date"])
                - _parse_api_utc(new_assessment["created_at"])
            ).total_seconds()
        )
        assert delta < 1, f"dashboard did not use the new assessment: {dash}"
        assert dash["last_checkin_date"] == log_b["local_date"], (
            f"last_checkin_date mismatch: {dash}"
        )
        assert dash["unread_alert_count"] == 0, f"unexpected unread count: {dash}"
        assert dash["active_alert"] is None, f"unexpected active alert: {dash}"

    runner.test(
        "ALRT-12 no re_assessment alert at 167h59m",
        no_reassessment_before_168h,
    )
    runner.test(
        "ALRT-13 re_assessment alert at 168h+1m",
        reassessment_alert_after_168h,
    )
    runner.test("ALRT-14 repeated reads reuse the alert", reassessment_dedup)
    runner.test(
        "DASH-03 dashboard exposes active re_assessment",
        dashboard_active_reassessment,
    )
    runner.test("ALRT-15 mark re_assessment alert read", mark_reassessment_read)
    runner.test(
        "ALRT-16 mark read is idempotent",
        mark_reassessment_read_idempotent,
    )
    runner.test(
        "ALRT-17 read alert is quiet within 24h",
        read_reassessment_quiet_within_24h,
    )
    runner.test(
        "ALRT-18 24h repeat reuses the same row",
        repeat_after_24h_reuses_alert,
    )
    runner.test("ALRT-19 cross-user alert isolation", cross_user_isolation)
    runner.test(
        "ALRT-20 new assessment resolves re_assessment",
        new_assessment_resolves_reassessment,
    )

    # ---- daily_log day rollover and dashboard from empty state ---------
    email_c = unique_email("alerts_c")
    auth_c = register(runner, email_c, full_name="E2E Alerts C")
    token_c = auth_c["token"]
    user_c = auth_c["user"]["id"]

    def day_rollover_replaces_daily_log() -> None:
        alerts = get_alerts(runner, token_c)
        assert len(alerts) == 1, f"expected one daily_log alert: {alerts}"
        old = alerts[0]
        assert old["type"] == "daily_log", f"unexpected alert: {old}"
        assert alert_sql_count(runner, user_c) == 1, "unexpected alert row"

        status, body = runner.api(
            "PUT", f"/api/alerts/{old['id']}/read", token=token_c
        )
        assert status == 200 and body["is_read"] is True, f"not read: {body}"

        set_alert_created_age(
            runner,
            old["id"],
            user_c,
            age_minutes=24 * 60 + 1,
        )

        alerts = get_alerts(runner, token_c)
        assert len(alerts) == 2, f"expected old and new alerts: {alerts}"
        old_after = [a for a in alerts if a["id"] == old["id"]]
        assert len(old_after) == 1 and old_after[0]["resolved_at"], (
            f"stale daily_log alert should resolve: {alerts}"
        )
        new_active = active_alerts(alerts, "daily_log")
        assert len(new_active) == 1, f"expected one fresh daily_log alert: {alerts}"
        new = new_active[0]
        assert new["id"] != old["id"], "day rollover must raise a fresh row"
        assert new["is_read"] is False and new["read_at"] is None, (
            f"fresh alert should be unread: {new}"
        )
        assert new["resolved_at"] is None, f"fresh alert should be active: {new}"

        assert alert_sql_count(runner, user_c) == 2, "unexpected alert row count"
        assert alert_sql_count(runner, user_c, unresolved=True) == 1, (
            "expected exactly one unresolved alert"
        )
        assert alert_sql_count(
            runner, user_c, unresolved=True, read=False
        ) == 1, "expected exactly one unread, unresolved alert"
        state["c_new_alert"] = new

    def dashboard_empty_assessment_state() -> None:
        status, dash = runner.api("GET", "/api/dashboard", token=token_c)
        assert status == 200, f"expected 200, got {status}: {dash}"
        assert dash["latest_level"] is None, f"unexpected level: {dash}"
        assert dash["last_assessment_date"] is None, (
            f"unexpected assessment date: {dash}"
        )
        assert dash["last_checkin_date"] is None, f"unexpected check-in: {dash}"
        assert dash["unread_alert_count"] == 1, f"unexpected unread count: {dash}"
        active = dash["active_alert"]
        assert active is not None, f"expected an active alert: {dash}"
        assert active["id"] == state["c_new_alert"]["id"], "active alert mismatch"
        assert active["type"] == "daily_log", f"unexpected type: {active}"

    def alerts_and_dashboard_require_auth() -> None:
        for path in ("/api/alerts", "/api/dashboard"):
            status, body = runner.api("GET", path)
            assert status == 401, f"{path}: expected 401, got {status}: {body}"
            assert body.get("code") == "unauthorized", (
                f"{path}: unexpected body: {body}"
            )

    runner.test(
        "ALRT-21 day rollover replaces stale daily_log",
        day_rollover_replaces_daily_log,
    )
    runner.test(
        "DASH-04 dashboard from empty assessment state",
        dashboard_empty_assessment_state,
    )
    runner.test(
        "ALRT-22 alerts and dashboard require authentication",
        alerts_and_dashboard_require_auth,
    )


def header_value(headers: dict[str, str], name: str) -> str:
    for key, value in headers.items():
        if key.lower() == name.lower():
            return value
    return ""


def _b64url_encode(raw: bytes) -> str:
    return base64.urlsafe_b64encode(raw).rstrip(b"=").decode("ascii")


def _b64url_decode(text: str) -> bytes:
    return base64.urlsafe_b64decode(text + "=" * (-len(text) % 4))


def _make_jwt(
    claims: dict[str, Any],
    *,
    key: str | None = None,
    header: dict[str, Any] | None = None,
) -> str:
    header = header or {"alg": "HS256" if key else "none", "typ": "JWT"}
    signing_input = ".".join(
        [
            _b64url_encode(json.dumps(header, separators=(",", ":")).encode()),
            _b64url_encode(json.dumps(claims, separators=(",", ":")).encode()),
        ]
    )
    if not key:
        return f"{signing_input}."
    signature = hmac.new(
        key.encode(), signing_input.encode(), hashlib.sha256
    ).digest()
    return f"{signing_input}.{_b64url_encode(signature)}"


def _tamper_claims(token: str, changes: dict[str, Any]) -> str:
    header, payload, signature = token.split(".")
    claims = json.loads(_b64url_decode(payload))
    claims.update(changes)
    payload = _b64url_encode(json.dumps(claims, separators=(",", ":")).encode())
    return f"{header}.{payload}.{signature}"


def log_count(runner: Runner, email: str) -> int:
    return sql_required(
        runner.sql_scalar,
        "SELECT COUNT(*) FROM dbo.DailyLogs d "
        "JOIN dbo.Users u ON u.Id = d.UserId "
        f"WHERE u.Email = '{email}'",
    )


def run_security(runner: Runner) -> None:
    # ---- fixtures -----------------------------------------------------
    auth_email = unique_email("security_auth")
    auth = register(runner, auth_email, full_name="E2E Security Auth")
    auth_token = auth["token"]
    auth_body = {
        "full_name": "E2E Security Auth",
        "age": 20,
        "gender": "male",
        "academic_year": 2,
        "time_zone_id": "UTC",
    }

    other_email = unique_email("security_other")
    other = register(
        runner, other_email, full_name="E2E Security Other", gender="female"
    )
    other_token = other["token"]
    other_user_id = other["user"]["id"]

    log_body = {
        "mood": 3,
        "sleep_hours": 7.0,
        "study_hours": 4.0,
        "stress_level": 4.0,
        "tasks_count": 1,
        "notes": "E2E security check-in.",
    }
    status, other_log = runner.api(
        "POST", "/api/logs", log_body, token=other_token
    )
    assert status == 201, f"other fixture log failed: {status}: {other_log}"

    log_validation_email = unique_email("security_log_validation")
    log_validation = register(
        runner, log_validation_email, full_name="E2E Security Log Validation"
    )
    log_validation_token = log_validation["token"]

    boundary_email = unique_email("security_log_boundary")
    boundary = register(
        runner, boundary_email, full_name="E2E Security Log Boundary"
    )
    boundary_token = boundary["token"]

    timezone_email = unique_email("security_timezone")
    timezone = register(
        runner, timezone_email, full_name="E2E Security TimeZone"
    )
    timezone_token = timezone["token"]

    fresh_email = unique_email("security_fresh")
    fresh = register(runner, fresh_email, full_name="E2E Security Fresh")
    fresh_token = fresh["token"]

    unknown_props_email = unique_email("security_unknown_props")
    unknown_props = register(
        runner, unknown_props_email, full_name="E2E Security Unknown Props"
    )
    unknown_props_token = unknown_props["token"]

    owner_email = unique_email("security_owner")
    owner = register(runner, owner_email, full_name="E2E Security Owner")
    owner_token = owner["token"]
    status, owner_log = runner.api("POST", "/api/logs", log_body, token=owner_token)
    assert status == 201, f"owner fixture log failed: {status}: {owner_log}"

    alert_owner = register(
        runner, unique_email("security_alert_owner"), full_name="E2E Alert Owner"
    )
    alert_owner_token = alert_owner["token"]
    submit_assessment(runner, alert_owner_token, RISK_VECTORS["Medium"], "Medium")
    status, alerts = runner.api("GET", "/api/alerts", token=alert_owner_token)
    assert status == 200 and len(alerts) == 1, f"alert fixture failed: {alerts}"
    owner_alert = alerts[0]
    assert owner_alert["type"] == "daily_log", f"unexpected fixture: {owner_alert}"

    # ---- SEC-01: every protected endpoint rejects a missing token ------
    protected_routes: list[tuple[str, str, dict[str, Any] | None]] = [
        ("GET", "/api/profile/me", None),
        ("PUT", "/api/profile/me", auth_body),
        ("GET", "/api/guidance", None),
        ("POST", "/api/assessments", assessment_payload(RISK_VECTORS["Low"])),
        ("GET", "/api/logs", None),
        ("POST", "/api/logs", log_body),
        ("GET", "/api/logs/today", None),
        ("GET", "/api/logs/00000000-0000-0000-0000-000000000001", None),
        ("GET", "/api/alerts", None),
        ("PUT", "/api/alerts/00000000-0000-0000-0000-000000000002/read", None),
        ("GET", "/api/dashboard", None),
    ]

    def all_protected_endpoints_require_auth() -> None:
        for method, path, payload in protected_routes:
            status, body, headers = runner.api_full(method, path, payload)
            assert status == 401, f"{method} {path}: expected 401, got {status}: {body}"
            assert body.get("code") == "unauthorized", f"{method} {path}: {body}"
            assert body.get("status") == 401, f"{method} {path}: {body}"
            assert body.get("title") == "Unauthorized", f"{method} {path}: {body}"
            assert body.get("detail"), f"{method} {path}: missing detail: {body}"
            assert "application/problem+json" in header_value(
                headers, "Content-Type"
            ), f"{method} {path}: wrong content type"
            assert header_value(headers, "WWW-Authenticate") == "Bearer", (
                f"{method} {path}: missing or wrong WWW-Authenticate"
            )

    # ---- SEC-02: auth routes remain anonymous -------------------------
    def auth_routes_stay_anonymous() -> None:
        status, body = runner.api("POST", "/api/auth/login", {})
        assert status == 400, f"login should bind anonymously: {status}: {body}"
        assert body.get("code") == "validation_error", f"unexpected: {body}"

        status, body = runner.api(
            "POST",
            "/api/auth/login",
            {"email": auth_email, "password": "WrongPassword1!"},
        )
        assert status == 401, f"expected 401, got {status}: {body}"
        assert body.get("code") == "invalid_credentials", f"unexpected: {body}"

        status, body = runner.api("POST", "/api/auth/register", {})
        assert status == 400, f"register should bind anonymously: {status}: {body}"
        assert body.get("code") == "validation_error", f"unexpected: {body}"

    # ---- SEC-03: malformed and tampered JWTs --------------------------
    def malformed_and_tampered_tokens_rejected() -> None:
        now = int(time.time())
        claims = {
            "sub": auth["user"]["id"],
            "iss": "ReVive.Api",
            "aud": "ReVive.Client",
            "iat": now,
            "nbf": now,
            "exp": now + 3600,
        }
        none_token = _make_jwt(claims)
        random_key_token = _make_jwt(claims, key=secrets.token_hex(32))
        tampered = _tamper_claims(auth_token, {"sub": other_user_id})
        variants = [
            ("basic scheme", {"Authorization": "Basic dXNlcjpwYXNz"}),
            ("scheme without token", {"Authorization": "Bearer"}),
            ("blank bearer token", {"Authorization": "Bearer "}),
            ("garbage token", {"Authorization": "Bearer not-a-jwt"}),
            ("appended characters", {"Authorization": f"Bearer {auth_token}x"}),
            ("alg none", {"Authorization": f"Bearer {none_token}"}),
            ("wrong signing key", {"Authorization": f"Bearer {random_key_token}"}),
            ("tampered subject", {"Authorization": f"Bearer {tampered}"}),
        ]
        for label, headers in variants:
            status, body, response_headers = runner.api_full(
                "GET", "/api/dashboard", headers=headers
            )
            assert status == 401, f"{label}: expected 401, got {status}: {body}"
            assert body.get("code") == "unauthorized", f"{label}: {body}"
            assert header_value(response_headers, "WWW-Authenticate") == "Bearer", (
                f"{label}: missing WWW-Authenticate"
            )

        # The tampered token keeps a valid structure but changes the subject.
        assert tampered.count(".") == 2, "tampered token is not a JWT"

    # ---- SEC-04: a valid token is accepted everywhere -----------------
    def valid_token_accepted_on_every_endpoint() -> None:
        status, body, headers = runner.api_full(
            "GET", "/api/profile/me", token=auth_token
        )
        assert status == 200, f"profile: {status}: {body}"
        assert body["id"] == auth["user"]["id"], f"wrong profile: {body}"
        assert "application/json" in header_value(headers, "Content-Type")

        status, body = runner.api(
            "PUT", "/api/profile/me", auth_body, token=auth_token
        )
        assert status == 200, f"profile update: {status}: {body}"

        status, body = runner.api("GET", "/api/guidance", token=auth_token)
        assert status == 404, f"guidance: expected 404, got {status}: {body}"
        assert body.get("code") == "no_assessment", f"guidance: {body}"

        status, body = runner.api("GET", "/api/logs", token=auth_token)
        assert status == 200, f"logs: {status}: {body}"
        assert body == [], f"unexpected logs: {body}"

        status, body = runner.api("GET", "/api/logs/today", token=auth_token)
        assert status == 404, f"logs/today: expected 404, got {status}: {body}"
        assert body.get("code") == "log_not_found", f"logs/today: {body}"

        status, body = runner.api(
            "GET", "/api/logs/00000000-0000-0000-0000-000000000001",
            token=auth_token,
        )
        assert status == 404, f"log by id: expected 404, got {status}: {body}"
        assert body.get("code") == "log_not_found", f"log by id: {body}"

        status, body = runner.api("GET", "/api/alerts", token=auth_token)
        assert status == 200, f"alerts: {status}: {body}"
        assert isinstance(body, list), f"alerts: {body}"

        status, body = runner.api(
            "PUT",
            "/api/alerts/00000000-0000-0000-0000-000000000002/read",
            token=auth_token,
        )
        assert status == 404, f"alert read: expected 404, got {status}: {body}"
        assert body.get("code") == "alert_not_found", f"alert read: {body}"

        status, body = runner.api("GET", "/api/dashboard", token=auth_token)
        assert status == 200, f"dashboard: {status}: {body}"

        status, body = runner.api("POST", "/api/logs", log_body, token=auth_token)
        assert status == 201, f"log create: {status}: {body}"

        assessment = submit_assessment(
            runner, auth_token, RISK_VECTORS["Low"], "Low"
        )
        assert assessment["risk_level"] == "Low", f"assessment: {assessment}"

    # ---- SEC-05: expired token (needs the signing key) ----------------
    def expired_token_rejected() -> None:
        key = os.environ.get("Jwt__SigningKey")
        if not key:
            raise SkipTest(
                "BLOCKED: Jwt__SigningKey is not available to the harness, "
                "so an expired token cannot be minted"
            )

        now = int(time.time())
        token = _make_jwt(
            {
                "sub": auth["user"]["id"],
                "iss": "ReVive.Api",
                "aud": "ReVive.Client",
                "iat": now - 7200,
                "nbf": now - 7200,
                "exp": now - 3600,
            },
            key=key,
        )
        status, body, _ = runner.api_full("GET", "/api/dashboard", token=token)
        assert status == 401, f"expired token: expected 401, got {status}: {body}"
        assert body.get("code") == "unauthorized", f"expired token: {body}"

    # ---- SEC-06..08: authorization and cross-user isolation -----------
    def logs_are_isolated() -> None:
        status, body = runner.api(
            "GET", f"/api/logs/{owner_log['id']}", token=owner_token
        )
        assert status == 200 and body["id"] == owner_log["id"], (
            f"owner cannot read own log: {status}: {body}"
        )

        status, body = runner.api(
            "GET", f"/api/logs/{owner_log['id']}", token=other_token
        )
        assert status == 404, f"expected 404, got {status}: {body}"
        assert body.get("code") == "log_not_found", f"unexpected: {body}"

        status, other_logs = runner.api("GET", "/api/logs", token=other_token)
        assert status == 200, f"other logs: {status}: {other_logs}"
        assert owner_log["id"] not in {log["id"] for log in other_logs}, (
            f"another user's log leaked: {other_logs}"
        )
        assert [log["id"] for log in other_logs] == [other_log["id"]], (
            f"unexpected logs for other: {other_logs}"
        )

        status, owner_logs = runner.api("GET", "/api/logs", token=owner_token)
        assert status == 200, f"owner logs: {status}: {owner_logs}"
        assert [log["id"] for log in owner_logs] == [owner_log["id"]], (
            f"unexpected logs for owner: {owner_logs}"
        )

    def alerts_are_isolated() -> None:
        status, other_alerts = runner.api("GET", "/api/alerts", token=other_token)
        assert status == 200, f"other alerts: {status}: {other_alerts}"
        assert other_alerts == [], f"other should have no alerts: {other_alerts}"

        status, body = runner.api(
            "PUT", f"/api/alerts/{owner_alert['id']}/read", token=other_token
        )
        assert status == 404, f"expected 404, got {status}: {body}"
        assert body.get("code") == "alert_not_found", f"unexpected: {body}"

        status, alerts = runner.api("GET", "/api/alerts", token=alert_owner_token)
        assert status == 200, f"owner alerts: {status}: {alerts}"
        target = [a for a in alerts if a["id"] == owner_alert["id"]]
        assert len(target) == 1, f"alert disappeared: {alerts}"
        assert target[0]["is_read"] is False, f"cross-user read changed it: {target}"
        assert target[0]["resolved_at"] is None, f"alert state changed: {target}"

    def per_user_endpoints_are_isolated() -> None:
        status, owner_profile = runner.api(
            "GET", "/api/profile/me", token=owner_token
        )
        assert status == 200, f"owner profile: {status}: {owner_profile}"
        assert owner_profile["email"] == owner_email.lower(), f"{owner_profile}"

        status, other_profile = runner.api(
            "GET", "/api/profile/me", token=other_token
        )
        assert status == 200, f"other profile: {status}: {other_profile}"
        assert other_profile["id"] == other_user_id, f"{other_profile}"
        assert other_profile["email"] == other_email.lower(), f"{other_profile}"

        status, guidance = runner.api(
            "GET", "/api/guidance", token=alert_owner_token
        )
        assert status == 200, f"owner guidance: {status}: {guidance}"
        assert guidance and all(
            item["risk_level"] == "Medium" for item in guidance
        ), f"unexpected guidance: {guidance}"

        status, body = runner.api("GET", "/api/guidance", token=other_token)
        assert status == 404, f"expected 404, got {status}: {body}"
        assert body.get("code") == "no_assessment", f"unexpected: {body}"

        status, owner_dash = runner.api(
            "GET", "/api/dashboard", token=alert_owner_token
        )
        assert status == 200, f"owner dashboard: {status}: {owner_dash}"
        assert owner_dash["unread_alert_count"] == 1, f"{owner_dash}"
        assert owner_dash["active_alert"]["id"] == owner_alert["id"], (
            f"{owner_dash}"
        )

        status, other_dash = runner.api(
            "GET", "/api/dashboard", token=other_token
        )
        assert status == 200, f"other dashboard: {status}: {other_dash}"
        assert other_dash["unread_alert_count"] == 0, f"{other_dash}"
        assert other_dash["active_alert"] is None, f"{other_dash}"
        assert other_dash["latest_level"] is None, f"{other_dash}"

    # ---- SEC-09: fallback policy still wins before routing ------------
    def unauthenticated_unknown_routes_still_return_401() -> None:
        cases = [
            ("unknown route", "GET", "/api/unknown"),
            ("wrong method on logs", "PATCH", "/api/logs"),
            ("wrong method on profile", "DELETE", "/api/profile/me"),
        ]
        for label, method, path in cases:
            status, body, headers = runner.api_full(method, path)
            assert status == 401, f"{label}: expected 401, got {status}: {body}"
            assert body.get("code") == "unauthorized", f"{label}: {body}"
            assert body.get("status") == 401, f"{label}: {body}"
            assert header_value(headers, "WWW-Authenticate") == "Bearer", (
                f"{label}: missing WWW-Authenticate"
            )

    runner.test(
        "SEC-01 all protected endpoints require authentication",
        all_protected_endpoints_require_auth,
    )
    runner.test(
        "SEC-02 auth endpoints remain anonymous", auth_routes_stay_anonymous
    )
    runner.test(
        "SEC-03 malformed and tampered tokens rejected",
        malformed_and_tampered_tokens_rejected,
    )
    runner.test(
        "SEC-04 valid token accepted on every endpoint",
        valid_token_accepted_on_every_endpoint,
    )
    runner.test("SEC-05 expired token rejected", expired_token_rejected)
    runner.test("SEC-06 cross-user daily logs isolated", logs_are_isolated)
    runner.test("SEC-07 cross-user alerts isolated", alerts_are_isolated)
    runner.test(
        "SEC-08 profile, guidance, dashboard scoped to caller",
        per_user_endpoints_are_isolated,
    )
    runner.test(
        "SEC-09 unauthenticated unknown routes still return 401",
        unauthenticated_unknown_routes_still_return_401,
    )

    # ---- VAL-01: registration validation ------------------------------
    unique_register_email = unique_email("security_register_invalid")
    register_base: dict[str, Any] = {
        "full_name": "E2E Security Register",
        "email": unique_register_email,
        "password": "Password123!",
        "age": 20,
        "gender": "male",
        "academic_year": 2,
        "time_zone": "UTC",
    }

    def registration_validation_matrix() -> None:
        cases: list[tuple[str, dict[str, Any], str | None]] = [
            ("short full name", {"full_name": "A"}, "full_name"),
            ("long full name", {"full_name": "A" * 101}, "full_name"),
            ("malformed email", {"email": "not-an-email"}, "email"),
            ("long email", {"email": "a" * 251 + "@x.com"}, "email"),
            ("short password", {"password": "Ab1"}, "password"),
            ("password without digit", {"password": "PasswordOnly"}, "password"),
            ("age below 18", {"age": 17}, "age"),
            ("age above 60", {"age": 61}, "age"),
            ("invalid gender", {"gender": "other"}, "gender"),
            ("academic year 0", {"academic_year": 0}, "academic_year"),
            ("academic year 5", {"academic_year": 5}, "academic_year"),
            ("unknown property", {"unexpected": True}, "unexpected"),
        ]
        for label, override, field in cases:
            payload = {**register_base, **override}
            status, body = runner.api(
                "POST", "/api/auth/register", payload
            )
            assert status == 400, f"{label}: expected 400, got {status}: {body}"
            assert body.get("code") == "validation_error", f"{label}: {body}"
            assert isinstance(body.get("errors"), dict), f"{label}: {body}"
            assert field in body["errors"], f"{label}: missing {field}: {body}"
            assert payload["password"] not in json.dumps(body), (
                f"{label}: password echoed in the error response"
            )

        # Missing required fields are rejected with snake_case keys.
        status, body = runner.api("POST", "/api/auth/register", {})
        assert status == 400 and body.get("code") == "validation_error", f"{body}"
        for field in ("full_name", "email", "password", "age", "gender"):
            assert field in body["errors"], f"missing {field} error: {body}"

    # ---- VAL-02: login validation -------------------------------------
    def login_validation_matrix() -> None:
        cases: list[tuple[str, dict[str, Any], str | None]] = [
            ("missing email", {"password": "Password123!"}, "email"),
            ("missing password", {"email": auth_email}, "password"),
            (
                "long email",
                {"email": "a" * 251 + "@x.com", "password": "Password123!"},
                "email",
            ),
            ("long password", {"password": "A1" * 40}, "password"),
            ("unknown property", {"unexpected": 1}, "unexpected"),
        ]
        for label, payload, field in cases:
            status, body = runner.api("POST", "/api/auth/login", payload)
            assert status == 400, f"{label}: expected 400, got {status}: {body}"
            assert body.get("code") == "validation_error", f"{label}: {body}"
            assert field in body["errors"], f"{label}: missing {field}: {body}"

        wrong_password = runner.api(
            "POST",
            "/api/auth/login",
            {"email": auth_email, "password": "WrongPassword1!"},
        )
        unknown_email = runner.api(
            "POST",
            "/api/auth/login",
            {"email": unique_email("security_unknown"), "password": "Password123!"},
        )
        assert wrong_password[0] == 401, f"wrong password: {wrong_password}"
        assert unknown_email[0] == 401, f"unknown email: {unknown_email}"
        assert wrong_password[1].get("code") == "invalid_credentials", (
            f"wrong password: {wrong_password[1]}"
        )
        assert unknown_email[1].get("code") == "invalid_credentials", (
            f"unknown email: {unknown_email[1]}"
        )
        assert wrong_password[1] == unknown_email[1], (
            "login errors differ; this can leak account existence"
        )

    # ---- VAL-03: profile validation and coercion ----------------------
    def profile_validation_matrix() -> None:
        cases: list[tuple[str, dict[str, Any], str]] = [
            ("age below 18", {"age": 17}, "age"),
            ("age above 60", {"age": 61}, "age"),
            ("academic year 0", {"academic_year": 0}, "academic_year"),
            ("academic year 5", {"academic_year": 5}, "academic_year"),
            ("invalid gender", {"gender": "other"}, "gender"),
            ("short full name", {"full_name": "A"}, "full_name"),
            ("empty full name", {"full_name": ""}, "full_name"),
            ("null full name", {"full_name": None}, "full_name"),
            ("long time zone", {"time_zone_id": "A" * 65}, "time_zone_id"),
        ]
        for label, override, field in cases:
            payload = {**auth_body, **override}
            status, body = runner.api(
                "PUT", "/api/profile/me", payload, token=auth_token
            )
            assert status == 400, f"{label}: expected 400, got {status}: {body}"
            assert body.get("code") == "validation_error", f"{label}: {body}"
            assert field in body["errors"], f"{label}: missing {field}: {body}"

        # Documented finding: numeric strings are coerced for byte fields.
        status, body = runner.api(
            "PUT",
            "/api/profile/me",
            {**auth_body, "age": "21", "academic_year": "3"},
            token=auth_token,
        )
        assert status == 200, f"numeric strings should coerce: {status}: {body}"
        assert body["age"] == 21 and body["academic_year"] == 3, f"{body}"

        # Unknown properties are rejected with 400 validation_error.
        status, body = runner.api(
            "PUT", "/api/profile/me", {**auth_body, "unexpected": True},
            token=auth_token,
        )
        assert status == 400, f"unknown profile property should be rejected: {status}: {body}"
        assert body.get("code") == "validation_error", f"unexpected body: {body}"

    # ---- VAL-04: daily log validation ---------------------------------
    log_base = {
        "mood": 3,
        "sleep_hours": 7.0,
        "study_hours": 4.0,
        "stress_level": 4.0,
        "tasks_count": 1,
        "notes": "E2E security log validation.",
    }

    def daily_log_validation_matrix() -> None:
        cases: list[tuple[str, dict[str, Any], str]] = [
            ("mood 0", {"mood": 0}, "mood"),
            ("mood 6", {"mood": 6}, "mood"),
            ("fractional mood", {"mood": 3.5}, "mood"),
            ("sleep below 0", {"sleep_hours": -0.1}, "sleep_hours"),
            ("sleep above 24", {"sleep_hours": 24.1}, "sleep_hours"),
            ("study below 0", {"study_hours": -0.1}, "study_hours"),
            ("study above 24", {"study_hours": 24.1}, "study_hours"),
            ("stress below 0", {"stress_level": -0.1}, "stress_level"),
            ("stress above 10", {"stress_level": 10.1}, "stress_level"),
            ("negative tasks", {"tasks_count": -1}, "tasks_count"),
            ("tasks overflow", {"tasks_count": 2147483648}, "tasks_count"),
            ("notes above 500", {"notes": "x" * 501}, "notes"),
        ]
        for label, override, field in cases:
            payload = {**log_base, **override}
            status, body = runner.api(
                "POST", "/api/logs", payload, token=log_validation_token
            )
            assert status == 400, f"{label}: expected 400, got {status}: {body}"
            assert body.get("code") == "validation_error", f"{label}: {body}"
            assert field in body["errors"], f"{label}: missing {field}: {body}"

        assert log_count(runner, log_validation_email) == 0, (
            "invalid daily log input persisted a row"
        )

    def daily_log_boundaries_accepted() -> None:
        lower = {
            "mood": 1,
            "sleep_hours": 0.0,
            "study_hours": 0.0,
            "stress_level": 0.0,
            "tasks_count": 0,
            "notes": "",
        }
        upper = {
            "mood": 5,
            "sleep_hours": 24.0,
            "study_hours": 24.0,
            "stress_level": 10.0,
            "tasks_count": 5,
            "notes": "x" * 500,
        }
        for label, payload in (("lower", lower), ("upper", upper)):
            status, body = runner.api(
                "POST", "/api/logs", payload, token=boundary_token
            )
            assert status in (200, 201), f"{label}: {status}: {body}"

        # Documented finding: numeric strings are coerced for log fields.
        status, body = runner.api(
            "POST",
            "/api/logs",
            {
                "mood": "2",
                "sleep_hours": "7.5",
                "study_hours": "3",
                "stress_level": "4",
                "tasks_count": "2",
            },
            token=boundary_token,
        )
        assert status == 200, f"numeric strings should coerce: {status}: {body}"
        assert body["mood"] == 2 and body["sleep_hours"] == 7.5, f"{body}"
        assert body["tasks_count"] == 2, f"{body}"
        assert log_count(runner, boundary_email) == 1, (
            "same-day upsert created multiple rows"
        )

    # ---- VAL-05: malformed request bodies -----------------------------
    def malformed_bodies_rejected() -> None:
        cases: list[tuple[str, str]] = [
            ("malformed JSON", '{"full_name":'),
            ("empty body", ""),
            ("JSON array", "[]"),
            ("JSON null", "null"),
        ]
        for label, raw in cases:
            status, body, headers = runner.api_raw_full(
                "POST", "/api/auth/register", raw
            )
            assert status == 400, f"{label}: expected 400, got {status}: {body}"
            assert body.get("code") == "validation_error", f"{label}: {body}"
            assert "request" in body.get("errors", {}), f"{label}: {body}"
            assert "application/problem+json" in header_value(
                headers, "Content-Type"
            ), f"{label}: wrong content type"

    def unsupported_media_type_documented() -> None:
        status, body, headers = runner.api_raw_full(
            "POST",
            "/api/auth/register",
            "hello",
            headers={"Content-Type": "text/plain"},
        )
        assert status == 415, f"expected 415, got {status}: {body}"
        assert "application/problem+json" in header_value(
            headers, "Content-Type"
        ), "415 should still be a problem response"
        # Documented finding: framework-generated 415 has no `code` extension.
        assert body.get("code") is None, f"415 shape changed: {body}"
        assert body.get("title") == "Unsupported Media Type", f"{body}"

    # ---- VAL-06: routing and method errors ----------------------------
    def routing_and_method_errors_documented() -> None:
        framework_cases: list[tuple[str, str, dict[str, Any] | None, int, str]] = [
            ("unknown route", "GET", "/api/unknown", None, 404, ""),
            ("invalid route guid", "GET", "/api/logs/not-a-guid", None, 404, ""),
            (
                "invalid alert guid",
                "PUT",
                "/api/alerts/not-a-guid/read",
                None,
                404,
                "",
            ),
            ("wrong method on logs", "PATCH", "/api/logs", None, 405, "GET, POST"),
            ("wrong method on profile", "DELETE", "/api/profile/me", None, 405, "GET, PUT"),
            (
                "wrong method on alert read",
                "POST",
                "/api/alerts/00000000-0000-0000-0000-000000000002/read",
                None,
                405,
                "PUT",
            ),
        ]
        for label, method, path, payload, expected, allow in framework_cases:
            status, body, headers = runner.api_full(
                method, path, payload, token=fresh_token
            )
            assert status == expected, f"{label}: expected {expected}, got {status}: {body}"
            assert body.get("status") == expected, f"{label}: {body}"
            expected_code = "not_found" if expected == 404 else "method_not_allowed"
            assert body.get("code") == expected_code, (
                f"{label}: expected code={expected_code!r}, got {body}"
            )
            if allow:
                assert header_value(headers, "Allow") == allow, (
                    f"{label}: unexpected Allow header"
                )

        # Custom not-found paths use the standard code extension.
        custom_cases: list[tuple[str, str, str]] = [
            ("log not found", "GET", f"/api/logs/{other_log['id']}"),
            (
                "alert not found",
                "PUT",
                "/api/alerts/00000000-0000-0000-0000-000000000002/read",
            ),
        ]
        for label, method, path in custom_cases:
            status, body = runner.api(method, path, token=fresh_token)
            assert status == 404, f"{label}: expected 404, got {status}: {body}"
            assert body.get("code") in ("log_not_found", "alert_not_found"), (
                f"{label}: {body}"
            )

    # ---- VAL-07: time zone fallback -----------------------------------
    def invalid_timezone_defaults_to_utc() -> None:
        payload = {
            "full_name": "E2E Security TimeZone Out",
            "email": unique_email("security_timezone_out"),
            "password": "Password123!",
            "age": 20,
            "gender": "male",
            "academic_year": 2,
            "time_zone": "Not/AZone",
        }
        status, body = runner.api("POST", "/api/auth/register", payload)
        assert status == 201, f"expected 201, got {status}: {body}"
        status, profile = runner.api(
            "GET", "/api/profile/me", token=body["token"]
        )
        assert status == 200 and profile["time_zone_id"] == "UTC", f"{profile}"

        status, profile = runner.api(
            "PUT",
            "/api/profile/me",
            {**auth_body, "time_zone_id": "Not/AZone"},
            token=timezone_token,
        )
        assert status == 200, f"expected 200, got {status}: {profile}"
        assert profile["time_zone_id"] == "UTC", (
            f"invalid time zone should fall back to UTC: {profile}"
        )

    # ---- VAL-10: unknown properties are rejected on profile and logs --
    def unknown_properties_rejected() -> None:
        # All request DTOs reject unknown properties with 400 validation_error.
        status, body = runner.api(
            "PUT",
            "/api/profile/me",
            {**auth_body, "unexpected": True},
            token=unknown_props_token,
        )
        assert status == 400, f"profile: expected 400, got {status}: {body}"
        assert body.get("code") == "validation_error", f"profile: {body}"

        log_payload = {
            **log_base,
            "unexpected": True,
            "user_id": "00000000-0000-0000-0000-000000000009",
            "local_date": "1999-01-01",
        }
        status, body = runner.api(
            "POST", "/api/logs", log_payload, token=unknown_props_token
        )
        assert status == 400, f"log: expected 400, got {status}: {body}"
        assert body.get("code") == "validation_error", f"log: {body}"

        # Ensure client-sent user_id / local_date were never stored.
        status, logs = runner.api("GET", "/api/logs", token=unknown_props_token)
        assert status == 200 and logs == [], (
            f"rejected log payload must not persist user_id/local_date: {status}: {logs}"
        )

    runner.test(
        "VAL-01 registration validation matrix", registration_validation_matrix
    )
    runner.test("VAL-02 login validation matrix", login_validation_matrix)
    runner.test(
        "VAL-03 profile validation and coercion", profile_validation_matrix
    )
    runner.test(
        "VAL-04 daily log validation matrix", daily_log_validation_matrix
    )
    runner.test(
        "VAL-05 daily log boundaries and coercion",
        daily_log_boundaries_accepted,
    )
    runner.test(
        "VAL-06 malformed and empty bodies rejected", malformed_bodies_rejected
    )
    runner.test(
        "VAL-07 unsupported media type (documented finding)",
        unsupported_media_type_documented,
    )
    runner.test(
        "VAL-08 framework 404/405 include error code",
        routing_and_method_errors_documented,
    )
    runner.test(
        "VAL-09 invalid time zone defaults to UTC (documented finding)",
        invalid_timezone_defaults_to_utc,
    )
    runner.test(
        "VAL-10 unknown properties rejected on profile and logs",
        unknown_properties_rejected,
    )

    # ---- ERR-01: standard error problem shape -------------------------
    def error_problem_shape_is_consistent() -> None:
        triggers: list[tuple[str, int, str, str, dict[str, Any] | None, str | None, bool]] = [
            ("login validation", 400, "POST", "/api/auth/login", {}, None, True),
            (
                "invalid credentials",
                401,
                "POST",
                "/api/auth/login",
                {"email": auth_email, "password": "WrongPassword1!"},
                None,
                False,
            ),
            ("missing token", 401, "GET", "/api/dashboard", None, None, False),
            (
                "email exists",
                409,
                "POST",
                "/api/auth/register",
                {**register_base, "email": auth_email},
                None,
                False,
            ),
            (
                "assessment cooldown",
                409,
                "POST",
                "/api/assessments",
                assessment_payload(RISK_VECTORS["Low"]),
                auth_token,
                False,
            ),
            (
                "no assessment",
                404,
                "GET",
                "/api/guidance",
                None,
                fresh_token,
                False,
            ),
            (
                "log not found",
                404,
                "GET",
                "/api/logs/today",
                None,
                fresh_token,
                False,
            ),
            (
                "alert not found",
                404,
                "PUT",
                "/api/alerts/00000000-0000-0000-0000-000000000002/read",
                None,
                fresh_token,
                False,
            ),
        ]
        codes = {
            "login validation": "validation_error",
            "invalid credentials": "invalid_credentials",
            "missing token": "unauthorized",
            "email exists": "email_exists",
            "assessment cooldown": "assessment_cooldown",
            "no assessment": "no_assessment",
            "log not found": "log_not_found",
            "alert not found": "alert_not_found",
        }
        for label, expected, method, path, payload, token, has_errors in triggers:
            status, body, headers = runner.api_full(
                method, path, payload, token=token
            )
            assert status == expected, f"{label}: expected {expected}, got {status}: {body}"
            assert isinstance(body, dict), f"{label}: {body}"
            assert body.get("code") == codes[label], f"{label}: {body}"
            assert body.get("status") == expected, f"{label}: {body}"
            assert body.get("type") == "about:blank", f"{label}: {body}"
            assert body.get("title"), f"{label}: missing title: {body}"
            assert body.get("detail"), f"{label}: missing detail: {body}"
            assert "application/problem+json" in header_value(
                headers, "Content-Type"
            ), f"{label}: wrong content type"
            if has_errors:
                assert isinstance(body.get("errors"), dict), f"{label}: {body}"
            else:
                assert "errors" not in body, f"{label}: unexpected errors: {body}"
            rendered = json.dumps(body)
            for leak in ("Exception", "System.", "ReVive.", " at "):
                assert leak not in rendered, f"{label}: response leaks internals"

    # ---- ERR-02: success responses ------------------------------------
    def success_responses_are_consistent() -> None:
        status, body, headers = runner.api_full(
            "GET", "/api/profile/me", token=fresh_token
        )
        assert status == 200 and "application/json" in header_value(
            headers, "Content-Type"
        ), f"profile: {status}: {body}"

        status, body, headers = runner.api_full(
            "POST", "/api/logs", log_base, token=fresh_token
        )
        assert status == 201, f"log create: expected 201, got {status}: {body}"
        assert "application/json" in header_value(headers, "Content-Type")
        location = header_value(headers, "Location")
        assert location and body["id"] in location, f"missing Location: {headers}"
        local_date = body["local_date"]

        status, body = runner.api("POST", "/api/logs", log_base, token=fresh_token)
        assert status == 200, f"same-day upsert should be 200: {status}: {body}"

        status, body = runner.api("GET", "/api/alerts", token=fresh_token)
        assert status == 200 and body == [], f"no alert expected: {body}"

        status, body = runner.api("GET", "/api/dashboard", token=fresh_token)
        assert status == 200, f"dashboard: {status}: {body}"
        assert body["last_checkin_date"] == local_date, f"{body}"
        assert body["unread_alert_count"] == 0, f"{body}"

        status, body, headers = runner.api_full(
            "PUT", f"/api/alerts/{owner_alert['id']}/read", token=alert_owner_token
        )
        assert status == 200, f"alert read: {status}: {body}"
        assert body["is_read"] is True and body["read_at"], f"{body}"
        assert "application/json" in header_value(headers, "Content-Type")

    # ---- ERR-03: ML error contract consistency ------------------------
    def ml_error_codes_are_consistent() -> None:
        if not runner.error_base_url or not runner.stub_url:
            raise SkipTest(
                "requires --error-base-url and --stub-url (isolated error backend)"
            )

        email = unique_email("security_ml")
        ml_auth = register_at(
            runner,
            runner.error_base_url,
            email,
            full_name="E2E Security ML",
        )
        payload = assessment_payload(RISK_VECTORS["Medium"])
        bodies: list[Any] = []

        cases = [
            (1.1, 502, "invalid_ml_response"),
            (7.7, 503, "ml_service_unavailable"),
            (0.5, 502, "ml_service_error"),
        ]
        for mode, expected_status, expected_code in cases:
            payload["stress_level"] = mode
            status, body, headers = runner.api_full_at(
                runner.error_base_url,
                "POST",
                "/api/assessments",
                payload,
                token=ml_auth["token"],
            )
            assert status == expected_status, (
                f"{mode}: expected {expected_status}, got {status}: {body}"
            )
            assert body.get("code") == expected_code, f"{mode}: {body}"
            assert "application/problem+json" in header_value(
                headers, "Content-Type"
            ), f"{mode}: ML error should be a problem response"
            bodies.append(body)

        # Dead factories were removed or aligned; these codes are never emitted.
        rendered = json.dumps(bodies)
        for wrong in ("ml_invalid_response", "ml_unavailable"):
            assert wrong not in rendered, f"unexpected code: {wrong}"

    # ---- SEC-DB-01: failed requests persist nothing -------------------
    def failed_requests_persist_nothing() -> None:
        for email in (log_validation_email, timezone_email):
            assert assessment_count(runner, email) == 0, (
                f"failed request persisted an assessment for {email}"
            )
            assert log_count(runner, email) == 0, (
                f"failed request persisted a log for {email}"
            )

        duplicate_unread = sql_required(
            runner.sql_scalar,
            "SELECT COUNT(*) FROM ("
            "SELECT UserId FROM dbo.Alerts "
            "WHERE ResolvedAt IS NULL AND IsRead = 0 "
            "GROUP BY UserId HAVING COUNT(*) > 1) x",
        )
        assert duplicate_unread == 0, (
            f"{duplicate_unread} users have multiple unread unresolved alerts"
        )

        read_mismatch = sql_required(
            runner.sql_scalar,
            "SELECT COUNT(*) FROM dbo.Alerts "
            "WHERE (IsRead = 0 AND ReadAt IS NOT NULL) "
            "OR (IsRead = 1 AND ReadAt IS NULL)",
        )
        assert read_mismatch == 0, f"{read_mismatch} alerts violate ReadAt invariants"

        orphan_alerts = sql_required(
            runner.sql_scalar,
            "SELECT COUNT(*) FROM dbo.Alerts al "
            "WHERE NOT EXISTS (SELECT 1 FROM dbo.Users u WHERE u.Id = al.UserId)",
        )
        assert orphan_alerts == 0, f"{orphan_alerts} alerts have no owner"

        invalid_types = sql_required(
            runner.sql_scalar,
            "SELECT COUNT(*) FROM dbo.Alerts "
            "WHERE Type NOT IN ('daily_log', 're_assessment')",
        )
        assert invalid_types == 0, f"{invalid_types} alerts have an invalid type"

    runner.test("ERR-01 error problem shape is consistent", error_problem_shape_is_consistent)
    runner.test(
        "ERR-02 success status and content type are consistent",
        success_responses_are_consistent,
    )
    runner.test(
        "ERR-03 ML error codes are consistent (documented finding)",
        ml_error_codes_are_consistent,
    )
    runner.test(
        "SEC-DB-01 failed requests persist nothing and invariants hold",
        failed_requests_persist_nothing,
    )


def main() -> None:
    parser = argparse.ArgumentParser(description="ReVive E2E test harness")
    parser.add_argument("--base-url", default="http://localhost:5105")
    parser.add_argument("--ml-url", default="http://127.0.0.1:8000")
    parser.add_argument(
        "--error-base-url",
        default=None,
        help="Isolated backend for ML failure-path tests (never for happy path)",
    )
    parser.add_argument(
        "--stub-url",
        default=None,
        help="Isolated ML error-path stub URL (only used for call-count checks)",
    )
    parser.add_argument(
        "--group",
        default="baseline",
        choices=[
            "baseline",
            "guidance",
            "assessment",
            "alerts",
            "security",
            "all",
        ],
    )
    parser.add_argument("--verbose", action="store_true")
    args = parser.parse_args()

    runner = Runner(
        args.base_url,
        args.ml_url,
        args.verbose,
        error_base_url=args.error_base_url,
        stub_url=args.stub_url,
    )
    print(f"ReVive E2E harness | API={runner.base_url} | ML={runner.ml_url}")
    if runner.error_base_url:
        print(f"Error-path backend: {runner.error_base_url}")
    print("-" * 72)

    if args.group in ("baseline", "all"):
        run_baseline(runner)
    if args.group in ("guidance", "all"):
        run_guidance(runner)
    if args.group in ("assessment", "all"):
        run_assessment(runner)
    if args.group in ("alerts", "all"):
        run_alerts(runner)
    if args.group in ("security", "all"):
        run_security(runner)

    print("-" * 72)
    print(
        f"Summary: PASS={runner.passed} FAIL={runner.failed} SKIP={runner.skipped}"
    )
    if runner.created_emails:
        print("Disposable test accounts created (safe to remove later):")
        for email in runner.created_emails:
            print(f"  - {email}")

    sys.exit(1 if runner.failed else 0)


if __name__ == "__main__":
    main()
