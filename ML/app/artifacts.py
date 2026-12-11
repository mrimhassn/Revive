"""Model artifact loading, validation, and inference."""

from __future__ import annotations

import json
import logging
import math
from dataclasses import dataclass
from pathlib import Path
from typing import Any

import joblib
import pandas as pd

from app.config import METADATA_PATH, MODEL_PATH
from app.schemas import PredictRequest, PredictResponse, RiskLevel

logger = logging.getLogger("revive.ml_service")

RISK_LEVELS: tuple[RiskLevel, ...] = ("Low", "Medium", "High")


class InferenceError(RuntimeError):
    """Raised when the model cannot produce a valid prediction."""


class ArtifactError(RuntimeError):
    """Raised when the model artifact or metadata is missing or invalid."""


@dataclass(frozen=True)
class ModelArtifacts:
    model: Any
    feature_names: list[str]
    class_mapping: dict[str, RiskLevel]
    model_version: str
    model_family: str
    artifact_name: str


def _read_json(path: Path, label: str) -> dict[str, Any]:
    if not path.is_file():
        raise ArtifactError(f"{label} file not found: {path}")

    try:
        payload = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError) as exc:
        raise ArtifactError(f"Could not read {label} file at {path}: {exc}") from exc

    if not isinstance(payload, dict):
        raise ArtifactError(f"{label} file at {path} must contain a JSON object")

    return payload


def _validate_metadata(
    metadata: dict[str, Any],
    model: Any,
) -> tuple[list[str], dict[str, RiskLevel], str, str, str]:
    model_version = metadata.get("model_version")
    if not isinstance(model_version, str) or not model_version.strip():
        raise ArtifactError("model_metadata.json must define a non-empty model_version")
    if len(model_version.strip()) > 50:
        raise ArtifactError("model_metadata.json model_version must be at most 50 characters")

    feature_names = metadata.get("feature_names")
    if (
        not isinstance(feature_names, list)
        or not feature_names
        or not all(isinstance(name, str) and name for name in feature_names)
    ):
        raise ArtifactError("model_metadata.json must define a non-empty feature_names list")

    if len(set(feature_names)) != len(feature_names):
        raise ArtifactError("model_metadata.json feature_names contains duplicates")

    schema_fields = list(PredictRequest.model_fields)
    if schema_fields != feature_names:
        raise ArtifactError(
            "PredictRequest fields do not match model feature order. "
            f"schema={schema_fields} metadata={feature_names}"
        )

    model_feature_names = getattr(model, "feature_names_in_", None)
    if model_feature_names is not None:
        model_feature_names = [str(name) for name in model_feature_names]
        if model_feature_names != feature_names:
            raise ArtifactError(
                "Model feature_names_in_ does not match metadata feature order. "
                f"model={model_feature_names} metadata={feature_names}"
            )

    model_classes = [int(class_id) for class_id in getattr(model, "classes_", [])]
    if not model_classes:
        raise ArtifactError("Loaded model does not expose a non-empty classes_ attribute")

    class_mapping = metadata.get("class_mapping")
    if not isinstance(class_mapping, dict):
        raise ArtifactError("model_metadata.json must define a class_mapping object")

    resolved_mapping: dict[str, RiskLevel] = {}
    for class_id in model_classes:
        key = str(class_id)
        label = class_mapping.get(key)
        if label not in RISK_LEVELS:
            raise ArtifactError(
                "model_metadata.json class_mapping has no valid label "
                f"for class {key!r}"
            )
        resolved_mapping[key] = label

    model_family = metadata.get("model_family")
    if not isinstance(model_family, str) or not model_family.strip():
        model_family = type(model).__name__

    artifact_name = metadata.get("artifact")
    if not isinstance(artifact_name, str) or not artifact_name.strip():
        artifact_name = MODEL_PATH.name

    return (
        list(feature_names),
        resolved_mapping,
        model_version.strip(),
        model_family,
        artifact_name,
    )


def _smoke_test(model: Any, feature_names: list[str]) -> None:
    """Fail fast at startup if the model cannot return probabilities."""
    frame = pd.DataFrame(
        [[0.0 for _ in feature_names]],
        columns=feature_names,
        dtype="float64",
    )
    try:
        probabilities = model.predict_proba(frame)
    except Exception as exc:
        raise ArtifactError(f"Model smoke test failed: {exc}") from exc

    if probabilities is None or len(probabilities) != 1:
        raise ArtifactError("Model smoke test returned an unexpected probability shape")


def load_artifacts() -> ModelArtifacts:
    """Load and validate the model and metadata exactly once at startup."""
    if not MODEL_PATH.is_file():
        raise ArtifactError(f"Model artifact not found: {MODEL_PATH}")

    try:
        model = joblib.load(MODEL_PATH)
    except Exception as exc:
        raise ArtifactError(
            f"Could not load model artifact at {MODEL_PATH}: {exc}"
        ) from exc

    metadata = _read_json(METADATA_PATH, "model metadata")
    (
        feature_names,
        class_mapping,
        model_version,
        model_family,
        artifact_name,
    ) = _validate_metadata(metadata, model)

    _smoke_test(model, feature_names)

    return ModelArtifacts(
        model=model,
        feature_names=feature_names,
        class_mapping=class_mapping,
        model_version=model_version,
        model_family=model_family,
        artifact_name=artifact_name,
    )


def predict(artifacts: ModelArtifacts, payload: PredictRequest) -> PredictResponse:
    """Run one prediction and return the contract response."""
    features = {
        name: float(getattr(payload, name))
        for name in artifacts.feature_names
    }
    frame = pd.DataFrame(
        [[features[name] for name in artifacts.feature_names]],
        columns=artifacts.feature_names,
        dtype="float64",
    )

    try:
        probabilities = artifacts.model.predict_proba(frame)
    except Exception as exc:
        raise InferenceError("Model prediction failed") from exc

    if probabilities is None or len(probabilities) != 1:
        raise InferenceError("Model returned an unexpected probability shape")

    row = probabilities[0]
    classes = [int(class_id) for class_id in artifacts.model.classes_]
    if len(classes) != len(row):
        raise InferenceError(
            "Model class count does not match the probability output width"
        )

    values = [float(probability) for probability in row]
    if any(
        not math.isfinite(value) or value < 0.0 or value > 1.0
        for value in values
    ):
        raise InferenceError("Model returned invalid probability values")

    if not math.isclose(sum(values), 1.0, abs_tol=1e-6):
        raise InferenceError("Model probabilities do not sum to 1")

    best_index = max(range(len(values)), key=values.__getitem__)
    class_id = classes[best_index]
    risk_level = artifacts.class_mapping[str(class_id)]

    return PredictResponse(
        risk_level=risk_level,
        model_version=artifacts.model_version,
    )
