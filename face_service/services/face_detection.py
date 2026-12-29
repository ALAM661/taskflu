"""Détection de visages avec le modèle YuNet (OpenCV Zoo)."""

from __future__ import annotations

from collections import OrderedDict
from hashlib import blake2b
from threading import Lock

import numpy as np
import cv2


class Face:
    """Résultat de détection d'un visage (ligne YuNet normalisée)."""

    def __init__(self, row: np.ndarray):
        self.row = np.asarray(row, dtype=np.float32)
        self.box = self.row[0:4]
        self.score = float(self.row[14])
        self.landmarks = self.row[4:14].reshape(5, 2)

    @property
    def width(self) -> float:
        return float(self.box[2])

    @property
    def height(self) -> float:
        return float(self.box[3])

    @property
    def area(self) -> float:
        return self.width * self.height


class FaceDetector:
    """Détecteur YuNet : un seul visage dominant par image."""

    def __init__(
        self,
        model_path: str,
        score_threshold: float = 0.6,
        nms_threshold: float = 0.3,
    ) -> None:
        self._detector = cv2.FaceDetectorYN.create(
            model_path, "", (320, 320), score_threshold=score_threshold, nms_threshold=nms_threshold
        )
        self._lock = Lock()
        self._cache: OrderedDict[bytes, np.ndarray | None] = OrderedDict()
        self._cache_limit = 16

    def detect(self, image: np.ndarray) -> list[Face]:
        height, width = image.shape[:2]
        contiguous = np.ascontiguousarray(image)
        digest = blake2b(digest_size=16)
        digest.update(np.asarray(contiguous.shape, dtype=np.int32).tobytes())
        digest.update(memoryview(contiguous))
        cache_key = digest.digest()

        with self._lock:
            if cache_key in self._cache:
                rows = self._cache[cache_key]
                self._cache.move_to_end(cache_key)
            else:
                self._detector.setInputSize((width, height))
                _, detected = self._detector.detect(contiguous)
                if detected is None:
                    rows = None
                else:
                    ordered = sorted(
                        (Face(row) for row in detected),
                        key=lambda face: face.area,
                        reverse=True,
                    )
                    rows = np.stack([face.row for face in ordered]) if ordered else None
                self._cache[cache_key] = rows
                if len(self._cache) > self._cache_limit:
                    self._cache.popitem(last=False)

        return [] if rows is None else [Face(row.copy()) for row in rows]

    def largest(self, image: np.ndarray) -> Face | None:
        faces = self.detect(image)
        return faces[0] if faces else None
