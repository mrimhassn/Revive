"""Runtime configuration for the ReVive ML service.

All paths are resolved from this file, so the service can be started from any
working directory. Environment variables can override the defaults.
"""

from __future__ import annotations

import os
from pathlib import Path

APP_DIR = Path(__file__).resolve().parent
ML_ROOT = APP_DIR.parent

SERVICE_NAME = "revive-ml-service"
SERVICE_VERSION = "1.0.0"

VALID_LOG_LEVELS = {"CRITICAL", "ERROR", "WARNING", "INFO", "DEBUG"}
LOG_LEVEL = os.getenv("LOG_LEVEL", "INFO").upper()
if LOG_LEVEL not in VALID_LOG_LEVELS:
    LOG_LEVEL = "INFO"


def _env_path(name: str, default: Path) -> Path:
    """Resolve an optional path override against the ML project root."""
    raw = os.getenv(name)
    if not raw:
        return default.resolve()

    candidate = Path(raw).expanduser()
    if not candidate.is_absolute():
        candidate = ML_ROOT / candidate
    return candidate.resolve()


MODEL_DIR = _env_path("MODEL_DIR", ML_ROOT / "models")
MODEL_PATH = _env_path("MODEL_PATH", MODEL_DIR / "burnout_classifier.joblib")
METADATA_PATH = _env_path("METADATA_PATH", MODEL_DIR / "model_metadata.json")
