"""Reconnaissance faciale avec le modèle SFace (embeddings 128-D)."""

from __future__ import annotations

import numpy as np
import cv2

from services.face_detection import Face


class FaceEmbedder:
    """Calcule des embeddings L2-normalisés à partir de visages alignés."""

    def __init__(self, model_path: str) -> None:
        self._recognizer = cv2.FaceRecognizerSF.create(model_path, "")

    def aligned(self, image: np.ndarray, face: Face) -> np.ndarray:
        """Recadre le visage en 112x112 selon les 5 points de repère.

        OpenCV 5.x n'expose plus l'alias snake_case « align_crop » :
        la méthode s'appelle « alignCrop » (présente également en 4.x).
        """
        align_crop = getattr(self._recognizer, "alignCrop", None) or getattr(
            self._recognizer, "align_crop"
        )

        return align_crop(image, face.row)

    def embedding(self, image: np.ndarray, face: Face) -> np.ndarray:
        aligned = self.aligned(image, face)
        return self.embedding_aligned(aligned)

    def embedding_aligned(self, aligned: np.ndarray) -> np.ndarray:
        feature = self._recognizer.feature(aligned)
        vector = np.asarray(feature, dtype=np.float64).flatten()
        norm = np.linalg.norm(vector)

        if norm < 1e-9:
            return vector

        return vector / norm

    @staticmethod
    def cosine(first: np.ndarray, second: np.ndarray) -> float:
        """Similarité cosinus entre deux embeddings normalisés."""
        return float(np.dot(first, second))
