"""Analyse de vivacité (anti-usurpation) pour le prototype facial.

Stratégie multi-indices sur une séquence de quelques secondes :

1. PRÉSENCE : au moins MIN_VALID_FRAMES visages nets et suffisamment grands.
2. MOUVEMENT : une photo tenue devant la caméra ne produit quasiment aucune
   variation entre les clichés alignés (énergie de mouvement < MIN_MOTION).
3. CHALLENGE ACTIF : l'utilisateur doit tourner la tête ; une photo statique
   ne peut pas modifier l'angle de yaw estimé (plage < MIN_YAW_RANGE).
4. COHÉRENCE : les embeddings de la séquence doivent correspondre à une seule
   et même personne (empêche le mélange de visages dans un même enrollement).

LIMITES ASSUMÉES DU PROTOTYPE : une vidéo rejouée sur écran peut produire du
mouvement et du yaw ; la protection reste donc heuristique et le prototype
n'est pas utilisable en production sans validation humaine préalable.
"""

from __future__ import annotations

import math

import cv2
import numpy as np

from services.face_detection import FaceDetector
from services.face_recognition import FaceEmbedder

MIN_VALID_FRAMES = 10
MIN_FACE_HEIGHT = 80.0  # pixels
MIN_YAW_RANGE = 12.0  # degrés (pseudo-yaw)
MIN_MOTION = 0.5  # énergie de mouvement minimale entre clichés
MAX_MOTION = 35.0
MIN_CONSISTENCY = 0.6  # cosinus moyen envers l'embedding moyen
MIN_PAIRWISE = 0.2  # cosinus minimal entre deux trames de la séquence
CROP_SIZE = 64


class LivenessAnalyzer:
    def analyze(
        self,
        detector: FaceDetector,
        embedder: FaceEmbedder,
        images: list[np.ndarray],
        purpose: str,
    ) -> dict:
        yaws: list[float] = []
        motions: list[float] = []
        heights: list[float] = []
        features: list[np.ndarray] = []
        previous_crop: np.ndarray | None = None

        for image in images:
            face = detector.largest(image)

            if face is None or face.height < MIN_FACE_HEIGHT:
                previous_crop = None
                continue

            yaws.append(self._estimate_yaw(face))
            heights.append(face.height)

            if purpose == "verify" and hasattr(embedder, "embedding_aligned"):
                aligned = embedder.aligned(image, face)
                gray = np.asarray(aligned, dtype=np.float32)

                if gray.ndim == 3:
                    gray = gray.mean(axis=2)

                crop = cv2.resize(
                    gray,
                    (CROP_SIZE, CROP_SIZE),
                    interpolation=cv2.INTER_AREA
                )

                feature = embedder.embedding_aligned(aligned)
            else:
                
                crop = self._aligned_crop(embedder, image, face)
                feature = embedder.embedding(image, face)

            motions.append(self._motion_energy(crop, previous_crop))
            previous_crop = crop

            features.append(feature)

        valid = len(features)
        metrics = {
            "frames_received": len(images),
            "frames_valid": valid,
            "face_height_avg": round(float(np.mean(heights)), 1) if heights else 0.0,
            "yaw_min": round(float(np.min(yaws)), 2) if yaws else 0.0,
            "yaw_max": round(float(np.max(yaws)), 2) if yaws else 0.0,
            "yaw_range": round(float(np.max(yaws) - np.min(yaws)), 2) if yaws else 0.0,
            "motion_avg": round(float(np.mean(motions)), 3) if motions else 0.0,
            "consistency": 0.0,
            "min_pairwise": 0.0,
            "purpose": purpose,
        }

        if valid == 0:
            return self._refuse(metrics, "Aucun visage détecté.")

        mean_embedding = np.mean(features, axis=0)
        norm = np.linalg.norm(mean_embedding)

        if norm < 1e-9:
            return self._refuse(metrics, "Embeddings invalides.")

        mean_embedding = mean_embedding / norm
        consistency = float(np.mean([np.dot(f, mean_embedding) for f in features]))
        pairwise = [
            float(np.dot(a, b))
            for i, a in enumerate(features)
            for b in features[i + 1:]
        ]
        min_pairwise = float(np.min(pairwise)) if pairwise else 1.0
        metrics["consistency"] = round(consistency, 4)
        metrics["min_pairwise"] = round(min_pairwise, 4)

        embedding = mean_embedding.astype(float).tolist()

        if valid < MIN_VALID_FRAMES:
            return self._refuse(metrics, "Séquence trop courte : maintenez votre visage dans le cadre.")

        if metrics["yaw_range"] < MIN_YAW_RANGE:
            return self._refuse(metrics, "Mouvement de tête non détecté (possible photo statique).")

        if metrics["motion_avg"] < MIN_MOTION:
            return self._refuse(metrics, "Absence de micro-mouvement naturel (possible photo).")

        if metrics["motion_avg"] > MAX_MOTION:
            return self._refuse(metrics, "Image trop instable, réessayez.")

        if consistency < MIN_CONSISTENCY or min_pairwise < MIN_PAIRWISE:
            return self._refuse(metrics, "Séquence incohérente : un seul visage doit rester visible.")

        return {
            "ok": True,
            "liveness": True,
            "embedding": embedding,
            "metrics": metrics,
            "reason": "OK",
        }

    def _refuse(self, metrics: dict, reason: str) -> dict:
        return {"ok": False, "liveness": False, "embedding": None, "metrics": metrics, "reason": reason}

    @staticmethod
    def _estimate_yaw(face) -> float:
        """Pseudo-yaw (degrés) à partir des repères oculaires et du nez."""
        right_eye, left_eye, nose = face.landmarks[0], face.landmarks[1], face.landmarks[2]
        eye_mid_x = (right_eye[0] + left_eye[0]) / 2.0
        eye_distance = max(abs(left_eye[0] - right_eye[0]), 1e-6)

        return math.degrees(math.atan2(float(nose[0] - eye_mid_x), eye_distance))

    @staticmethod
    def _aligned_crop(embedder: FaceEmbedder, image: np.ndarray, face) -> np.ndarray:
        aligned = embedder.aligned(image, face)
        gray = np.asarray(aligned, dtype=np.float32)

        if gray.ndim == 3:
            gray = gray.mean(axis=2)

        return cv2.resize(gray, (CROP_SIZE, CROP_SIZE), interpolation=cv2.INTER_AREA)

    @staticmethod
    def _motion_energy(crop: np.ndarray, previous: np.ndarray | None) -> float:
        if previous is None or crop.shape != previous.shape:
            return 0.0

        return float(np.mean(np.abs(crop - previous)))
