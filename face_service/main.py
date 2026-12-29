"""Service de reconnaissance faciale Carrez BioAuth (prototype local).

API privée, liée à 127.0.0.1 uniquement. Le navigateur ne dialogue jamais
directement avec ce service : Laravel (port 8015) fait office de proxy et
de validateur. Aucune image n'est stockée : les trames reçues sont traitées
en mémoire puis jetées.
"""

from __future__ import annotations

import base64
import logging
import os
import time
from contextlib import asynccontextmanager
from collections.abc import AsyncIterator

import cv2
import numpy as np
from fastapi import FastAPI, HTTPException
from pydantic import BaseModel, Field

from services.face_detection import FaceDetector
from services.face_recognition import FaceEmbedder
from services.liveness import LivenessAnalyzer

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger("carrez.face")

BASE_DIR = os.path.dirname(os.path.abspath(__file__))
DETECTION_MODEL = os.path.join(BASE_DIR, "models", "face_detection_yunet_2023mar.onnx")
RECOGNITION_MODEL = os.path.join(BASE_DIR, "models", "face_recognition_sface_2021dec.onnx")

detector = FaceDetector(DETECTION_MODEL)
embedder = FaceEmbedder(RECOGNITION_MODEL)
analyzer = LivenessAnalyzer()


@asynccontextmanager
async def lifespan(_: FastAPI) -> AsyncIterator[None]:
    warmup_started = time.perf_counter()
    detector.detect(np.zeros((320, 320, 3), dtype=np.uint8))
    embedder.embedding_aligned(np.zeros((112, 112, 3), dtype=np.uint8))
    logger.info('models_warmed_ms=%.1f', (time.perf_counter() - warmup_started) * 1000)
    yield


app = FastAPI(
    title="Carrez BioAuth - Face Service",
    version="0.1.0",
    lifespan=lifespan,
)


class DetectRequest(BaseModel):
    image: str = Field(min_length=1)


class AnalyzeRequest(BaseModel):
    frames: list[str] = Field(min_length=1, max_length=60)
    purpose: str = Field(default="verify", pattern="^(enroll|verify)$")


def _decode_image(data: str) -> np.ndarray:
    if "," in data and data.strip().startswith("data:"):
        data = data.split(",", 1)[1]

    try:
        buffer = base64.b64decode(data, validate=True)
    except Exception as error:
        raise HTTPException(status_code=400, detail="Image base64 invalide.") from error

    image = cv2.imdecode(np.frombuffer(buffer, dtype=np.uint8), cv2.IMREAD_COLOR)

    if image is None:
        raise HTTPException(status_code=400, detail="Image indécodable.")

    return image


@app.get("/health")
def health() -> dict:
    return {
        "status": "ok",
        "opencv": cv2.__version__,
        "models": {
            "detection": os.path.exists(DETECTION_MODEL),
            "recognition": os.path.exists(RECOGNITION_MODEL),
        },
    }


@app.post("/detect")
def detect(payload: DetectRequest) -> dict:
    """Détection temps réel (aperçu webcam) : jamais une authentification."""
    image = _decode_image(payload.image)
    faces = detector.detect(image)

    return {
        "detected": len(faces) > 0,
        "face_count": len(faces),
        "faces": [
            {
                "box": [round(float(f.box[0]), 1), round(float(f.box[1]), 1),
                        round(float(f.box[2]), 1), round(float(f.box[3]), 1)],
                "score": round(f.score, 3),
            }
            for f in faces[:3]
        ],
    }


@app.post("/analyze")
def analyze(payload: AnalyzeRequest) -> dict:
    """Analyse complète : vivacité anti-usurpation + embedding SFace.

    Renvoie l'embedding L2-normalisé uniquement si TOUS les indices de
    vivacité passent. Une simple détection ne suffit jamais.
    """
    request_started = time.perf_counter()
    decode_started = request_started
    images = [_decode_image(frame) for frame in payload.frames]
    decode_ms = (time.perf_counter() - decode_started) * 1000
    analysis_started = time.perf_counter()
    result = analyzer.analyze(detector, embedder, images, payload.purpose)
    analysis_ms = (time.perf_counter() - analysis_started) * 1000

    logger.info(
        "analyze purpose=%s ok=%s reason=%s valid=%s/%s yaw_range=%s motion=%s consistency=%s frames=%s decode_ms=%.1f analysis_ms=%.1f total_ms=%.1f",
        payload.purpose,
        result["ok"],
        result["reason"],
        result["metrics"]["frames_valid"],
        result["metrics"]["frames_received"],
        result["metrics"]["yaw_range"],
        result["metrics"]["motion_avg"],
        result["metrics"]["consistency"],
        len(payload.frames),
        decode_ms,
        analysis_ms,
        (time.perf_counter() - request_started) * 1000,
    )

    return result


if __name__ == "__main__":
    import uvicorn

    uvicorn.run(app, host="127.0.0.1", port=8016, log_level="info")
