"""Contract tests between the ASP.NET Core backend and FastAPI ML service."""

from __future__ import annotations

import json
import re
import sys
import unittest
from pathlib import Path
from typing import get_args

from fastapi.testclient import TestClient

REPO_ROOT = Path(__file__).resolve().parents[2]
ML_ROOT = REPO_ROOT / "ML"

if str(ML_ROOT) not in sys.path:
    sys.path.insert(0, str(ML_ROOT))

from app.main import app  # noqa: E402
from app.schemas import PredictRequest, PredictResponse, RiskLevel  # noqa: E402


def pascal_to_snake(name: str) -> str:
    """Convert PascalCase C# identifier to JsonNamingPolicy.SnakeCaseLower."""
    s1 = re.sub(r"(.)([A-Z][a-z]+)", r"\1_\2", name)
    return re.sub(r"([a-z0-9])([A-Z])", r"\1_\2", s1).lower()


def extract_pydantic_bounds(field_info) -> tuple[float, float]:
    """Extract (ge, le) numeric bounds from a Pydantic FieldInfo."""
    ge_val = None
    le_val = None
    for meta in field_info.metadata:
        if hasattr(meta, "ge"):
            ge_val = float(meta.ge)
        if hasattr(meta, "le"):
            le_val = float(meta.le)
    if ge_val is None or le_val is None:
        raise AssertionError(f"Missing ge/le bounds on field {field_info}")
    return ge_val, le_val


def parse_csharp_class_properties(cs_text: str, class_name: str) -> list[str]:
    """Extract public property names from a C# class declaration."""
    class_match = re.search(
        rf"public\s+(?:sealed\s+)?class\s+{re.escape(class_name)}\s*\{{",
        cs_text,
    )
    if not class_match:
        raise AssertionError(f"Class {class_name} not found")
    start = class_match.end()
    depth = 1
    idx = start
    while idx < len(cs_text) and depth > 0:
        if cs_text[idx] == "{":
            depth += 1
        elif cs_text[idx] == "}":
            depth -= 1
        idx += 1
    body = cs_text[start : idx - 1]
    return re.findall(r"public\s+[^\s]+\s+([A-Za-z0-9_]+)\s*\{", body)


class ContractBaselineTests(unittest.TestCase):
    """Verify schema, range, and payload contracts across .NET and FastAPI."""

    @classmethod
    def setUpClass(cls) -> None:
        cls.appsettings = json.loads(
            (REPO_ROOT / "appsettings.json").read_text(encoding="utf-8")
        )
        cls.json_schema = json.loads(
            (ML_ROOT / "schemas" / "predict_request.schema.json").read_text(
                encoding="utf-8"
            )
        )
        cls.assessment_config_cs = (
            REPO_ROOT / "Data" / "Configurations" / "AssessmentConfiguration.cs"
        ).read_text(encoding="utf-8")
        cls.iml_client_cs = (
            REPO_ROOT / "Services" / "Ml" / "IMlClient.cs"
        ).read_text(encoding="utf-8")
        cls.risk_levels_cs = (
            REPO_ROOT / "Common" / "Constants" / "RiskLevels.cs"
        ).read_text(encoding="utf-8")
        cls.metadata = json.loads(
            (ML_ROOT / "models" / "model_metadata.json").read_text(encoding="utf-8")
        )

    def test_a_feature_limits_match_across_all_layers(self) -> None:
        """Feature min/max limits must match across appsettings, Pydantic, JSON Schema, and EF Core."""
        appsettings_limits = {
            pascal_to_snake(k): (float(v["Min"]), float(v["Max"]))
            for k, v in self.appsettings["FeatureLimits"].items()
        }

        pydantic_limits = {
            name: extract_pydantic_bounds(field)
            for name, field in PredictRequest.model_fields.items()
        }

        schema_limits = {
            name: (float(prop["minimum"]), float(prop["maximum"]))
            for name, prop in self.json_schema["properties"].items()
        }

        db_matches = re.findall(
            r'HasCheckConstraint\(\s*"CK_Assessments_([A-Za-z0-9_]+)"\s*,\s*'
            r'"\[[A-Za-z0-9_]+\]\s*>=\s*(-?\d+(?:\.\d+)?)\s+AND\s+\[[A-Za-z0-9_]+\]\s*<=\s*(-?\d+(?:\.\d+)?)"',
            self.assessment_config_cs,
        )
        db_limits = {
            pascal_to_snake(col): (float(lo), float(hi))
            for col, lo, hi in db_matches
            if col != "RiskLevel"
        }

        self.assertEqual(set(appsettings_limits), set(pydantic_limits))
        self.assertEqual(set(schema_limits), set(pydantic_limits))
        self.assertEqual(set(db_limits), set(pydantic_limits))

        for feature in pydantic_limits:
            with self.subTest(feature=feature):
                self.assertEqual(
                    appsettings_limits[feature],
                    pydantic_limits[feature],
                    f"appsettings.json mismatch for {feature}",
                )
                self.assertEqual(
                    schema_limits[feature],
                    pydantic_limits[feature],
                    f"predict_request.schema.json mismatch for {feature}",
                )
                self.assertEqual(
                    db_limits[feature],
                    pydantic_limits[feature],
                    f"AssessmentConfiguration.cs CHECK constraint mismatch for {feature}",
                )

    def test_b_ml_predict_request_fields_match_pydantic(self) -> None:
        """MlPredictRequest properties (snake_case) must match PredictRequest fields in exact order."""
        cs_props = parse_csharp_class_properties(
            self.iml_client_cs, "MlPredictRequest"
        )
        cs_snake = [pascal_to_snake(p) for p in cs_props]
        pydantic_fields = list(PredictRequest.model_fields.keys())
        self.assertEqual(cs_snake, pydantic_fields)

    def test_c_response_fields_and_risk_levels_match(self) -> None:
        """MlPredictResponse fields and RiskLevels constants must match FastAPI and metadata."""
        cs_resp_props = parse_csharp_class_properties(
            self.iml_client_cs, "MlPredictResponse"
        )
        cs_resp_snake = [pascal_to_snake(p) for p in cs_resp_props]
        pydantic_resp_fields = list(PredictResponse.model_fields.keys())
        self.assertEqual(cs_resp_snake, pydantic_resp_fields)

        cs_risk_levels = set(
            re.findall(r'public\s+const\s+string\s+\w+\s*=\s*"([^"]+)"', self.risk_levels_cs)
        )
        pydantic_risk_levels = set(get_args(RiskLevel))
        metadata_risk_levels = set(self.metadata["class_mapping"].values())

        self.assertEqual(cs_risk_levels, pydantic_risk_levels)
        self.assertEqual(metadata_risk_levels, pydantic_risk_levels)

    def test_d_ml_client_shaped_payloads_against_fastapi(self) -> None:
        """Send MlClient-shaped payloads to FastAPI /predict and verify status/schema."""
        base_payload = {
            "stress_level": 5.5,
            "anxiety_score": 5.0,
            "depression_score": 4.0,
            "exam_pressure": 6.0,
            "study_hours_per_day": 6.0,
            "sleep_hours": 6.0,
            "social_support": 4.0,
            "financial_stress": 5.0,
            "family_expectation": 6.0,
            "physical_activity": 2.0,
        }

        with TestClient(app) as client:
            resp = client.post("/predict", json=base_payload)
            self.assertEqual(resp.status_code, 200, resp.text)
            body = resp.json()
            self.assertEqual(set(body.keys()), {"risk_level", "model_version"})
            self.assertIn(body["risk_level"], {"Low", "Medium", "High"})
            self.assertEqual(body["model_version"], self.metadata["model_version"])

            for field in ("sleep_hours", "study_hours_per_day"):
                for valid_val in (0, 10, 10.5, 24):
                    p = dict(base_payload, **{field: valid_val})
                    r = client.post("/predict", json=p)
                    self.assertEqual(
                        r.status_code,
                        200,
                        f"Expected 200 for {field}={valid_val}, got {r.status_code}: {r.text}",
                    )
                for invalid_val in (-0.1, 24.1):
                    p = dict(base_payload, **{field: invalid_val})
                    r = client.post("/predict", json=p)
                    self.assertEqual(
                        r.status_code,
                        422,
                        f"Expected 422 for {field}={invalid_val}, got {r.status_code}: {r.text}",
                    )

            extra_payload = dict(base_payload, unknown_field=1.0)
            r_extra = client.post("/predict", json=extra_payload)
            self.assertEqual(r_extra.status_code, 422, r_extra.text)


if __name__ == "__main__":
    unittest.main()
