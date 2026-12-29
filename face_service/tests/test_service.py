"""Tests du service facial Carrez BioAuth.

Les tests simulent les attaques par stubs : une vraie webcam ne peut pas
être utilisée en test automatisé. Les tests de bout en bout (caméra réelle)
se font manuellement selon le protocole documenté.
"""

from __future__ import annotations

import base64
import math
from collections import OrderedDict
from threading import Lock

import numpy as np
import pytest
from fastapi.testclient import TestClient

import main as service
from services.face_detection import Face, FaceDetector
from services.liveness import LivenessAnalyzer, MIN_VALID_FRAMES

client = TestClient(service.app)


def encode_image(image: np.ndarray) -> str:
    import cv2

    ok, buffer = cv2.imencode(".jpg", image)

    assert ok
    return base64.b64encode(buffer.tobytes()).decode("ascii")


def blank_image(width: int = 320, height: int = 240) -> np.ndarray:
    return np.zeros((height, width, 3), dtype=np.uint8)


# ---------------------------------------------------------------------------
# API
# ---------------------------------------------------------------------------


def test_health() -> None:
    response = client.get("/health")

    assert response.status_code == 200
    body = response.json()
    assert body["status"] == "ok"
    assert body["models"]["detection"] is True
    assert body["models"]["recognition"] is True


def test_model_warmup_runs_at_service_startup() -> None:
    with TestClient(service.app) as startup_client:
        response = startup_client.get("/health")

    assert response.status_code == 200
    assert response.json()["models"] == {"detection": True, "recognition": True}


def test_identical_frame_uses_cached_detection() -> None:
    class CountingDetector:
        def __init__(self) -> None:
            self.calls = 0

        def setInputSize(self, _size: tuple[int, int]) -> None:
            pass

        def detect(self, _image: np.ndarray) -> tuple[None, None]:
            self.calls += 1
            return None, None

    detector = FaceDetector.__new__(FaceDetector)
    fake = CountingDetector()
    detector._detector = fake
    detector._lock = Lock()
    detector._cache = OrderedDict()
    detector._cache_limit = 16
    image = blank_image()

    assert detector.detect(image) == []
    assert detector.detect(image.copy()) == []
    assert fake.calls == 1


def test_detect_on_blank_image() -> None:
    response = client.post("/detect", json={"image": encode_image(blank_image())})

    assert response.status_code == 200
    body = response.json()
    assert body["detected"] is False
    assert body["face_count"] == 0


def test_detect_rejects_invalid_base64() -> None:
    response = client.post("/detect", json={"image": "ceci-n-est-pas-du-base64!!"})

    assert response.status_code == 400


def test_analyze_without_face_refuses() -> None:
    frames = [encode_image(blank_image()) for _ in range(20)]

    response = client.post("/analyze", json={"frames": frames, "purpose": "enroll"})

    assert response.status_code == 200
    body = response.json()
    assert body["ok"] is False
    assert body["liveness"] is False
    assert body["embedding"] is None
    assert "Aucun visage" in body["reason"]


def test_analyze_rejects_empty_frames() -> None:
    response = client.post("/analyze", json={"frames": [], "purpose": "verify"})

    assert response.status_code == 422


def test_analyze_rejects_invalid_purpose() -> None:
    frames = [encode_image(blank_image())]

    response = client.post("/analyze", json={"frames": frames, "purpose": "hack"})

    assert response.status_code == 422


# ---------------------------------------------------------------------------
# Logique de vivacité (stubs)
# ---------------------------------------------------------------------------


class StubDetector:
    """Renvoie des visages fictifs avec le yaw demandé, image après image."""

    def __init__(self, yaws: list[float]) -> None:
        self._yaws = yaws
        self._index = -1

    def largest(self, image: np.ndarray) -> Face:
        self._index += 1
        yaw = self._yaws[self._index % len(self._yaws)]
        right_eye = (150.0, 180.0)
        left_eye = (250.0, 180.0)
        mid_x = (right_eye[0] + left_eye[0]) / 2.0
        eye_distance = left_eye[0] - right_eye[0]
        nose_x = mid_x + eye_distance * math.tan(math.radians(yaw))

        row = np.array(
            [
                100.0, 100.0, 200.0, 160.0,
                right_eye[0], right_eye[1],
                left_eye[0], left_eye[1],
                nose_x, 200.0,
                180.0, 260.0, 270.0, 260.0,
                0.95,
            ],
            dtype=np.float32,
        )

        return Face(row)


class StubEmbedder:
    """Aligned = image brute (64x64 gris) ; embedding constant."""

    def __init__(self, embedding: np.ndarray) -> None:
        self._embedding = embedding / np.linalg.norm(embedding)

    def aligned(self, image: np.ndarray, face: Face) -> np.ndarray:
        return image

    def embedding(self, image: np.ndarray, face: Face) -> np.ndarray:
        return self._embedding


def base_frame(index: int, noise: float) -> np.ndarray:
    frame = np.full((64, 64, 3), index, dtype=np.uint8)
    noise_layer = np.random.default_rng(index).integers(0, 255, (64, 64, 3))

    return np.clip(frame.astype(np.int16) + (noise_layer * (noise / 255.0)).astype(np.int16), 0, 255).astype(
        np.uint8
    )


def test_photo_statique_refusee() -> None:
    analyzer = LivenessAnalyzer()
    detector = StubDetector([0.0] * 20)
    embedder = StubEmbedder(np.ones(128))
    frames = [np.full((64, 64, 3), 100, dtype=np.uint8)] * 20

    result = analyzer.analyze(detector, embedder, frames, "verify")

    assert result["ok"] is False
    assert result["liveness"] is False
    assert result["embedding"] is None
    assert result["metrics"]["yaw_range"] < 1.0
    assert result["metrics"]["motion_avg"] < 0.5


def test_sequence_vivante_acceptee() -> None:
    analyzer = LivenessAnalyzer()
    yaws = [0.0] * 5 + [18.0] * 5 + [-18.0] * 5
    detector = StubDetector(yaws)
    embedder = StubEmbedder(np.ones(128))
    frames = [base_frame(i, noise=3.0) for i in range(len(yaws))]

    result = analyzer.analyze(detector, embedder, frames, "enroll")

    assert result["ok"] is True, result["reason"]
    assert result["liveness"] is True
    assert result["embedding"] is not None
    assert len(result["embedding"]) == 128
    assert result["metrics"]["yaw_range"] >= 30.0
    assert result["metrics"]["motion_avg"] > 0.5
    assert result["metrics"]["consistency"] > 0.9


def test_sequence_trop_courte_refusee() -> None:
    analyzer = LivenessAnalyzer()
    yaws = [0.0] * (MIN_VALID_FRAMES - 2) + [20.0]
    detector = StubDetector(yaws)
    embedder = StubEmbedder(np.ones(128))
    frames = [base_frame(i, noise=3.0) for i in range(len(yaws))]

    result = analyzer.analyze(detector, embedder, frames, "enroll")

    assert result["ok"] is False
    assert "Séquence trop courte" in result["reason"]


def test_sequence_incoherente_refusee() -> None:
    """Empêche l'enrôlement de deux personnes différentes en une séquence."""
    analyzer = LivenessAnalyzer()
    yaws = [0.0, 18.0, -18.0] * 6
    detector = StubDetector(yaws)
    frames = [base_frame(i, noise=3.0) for i in range(len(yaws))]

    # On alterne artificiellement deux identités via un embedder à deux vecteurs.
    class TwoIdentityEmbedder(StubEmbedder):
        def __init__(self) -> None:
            super().__init__(np.ones(128))
            self._first = np.zeros(128)
            self._first[0] = 1.0
            self._second = np.zeros(128)
            self._second[1] = 1.0
            self._count = 0

        def embedding(self, image: np.ndarray, face: Face) -> np.ndarray:
            self._count += 1
            return self._first if self._count % 2 == 1 else self._second

    result = analyzer.analyze(detector, TwoIdentityEmbedder(), frames, "enroll")

    assert result["ok"] is False
    assert "incohérente" in result["reason"]


def test_mouvement_excessif_refuse() -> None:
    analyzer = LivenessAnalyzer()
    yaws = [0.0, 20.0, -20.0] * 5
    detector = StubDetector(yaws)
    embedder = StubEmbedder(np.ones(128))
    frames = [base_frame(i, noise=255.0) for i in range(len(yaws))]

    result = analyzer.analyze(detector, embedder, frames, "verify")

    assert result["ok"] is False
    assert "instable" in result["reason"]
