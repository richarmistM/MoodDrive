"""Local FER inference. Uploaded frames are never written to disk."""

from io import BytesIO
from pathlib import Path
from threading import Lock

MODEL = Path(__file__).resolve().parents[1] / "emotion/data/model.keras"
LABELS = ("anger", "disgust", "fear", "happiness", "sadness", "surprise", "neutral")
_lock = Lock()
_model = _detector = None


class InvalidImage(ValueError):
    pass


def recognize(raw):
    global _model, _detector
    import cv2
    import numpy as np
    from PIL import Image, ImageOps

    try:
        with Image.open(BytesIO(raw), formats=["JPEG", "PNG", "WEBP"]) as image:
            if image.width * image.height > 8_000_000:
                raise InvalidImage("Image exceeds 8 megapixels")
            image.thumbnail((1280, 1280))
            gray = np.asarray(ImageOps.exif_transpose(image).convert("L"))
    except (OSError, Image.DecompressionBombError, SyntaxError) as exc:
        raise InvalidImage("Invalid image") from exc

    with _lock:
        if _detector is None:
            # In-memory loading also works on Windows with non-ASCII paths.
            xml = Path(cv2.data.haarcascades, "haarcascade_frontalface_default.xml")
            storage = cv2.FileStorage(
                xml.read_text(encoding="utf8"),
                cv2.FILE_STORAGE_MEMORY | cv2.FILE_STORAGE_READ,
            )
            detector = cv2.CascadeClassifier()
            if not detector.read(storage.getFirstTopLevelNode()):
                raise RuntimeError("Face detector unavailable")
            _detector = detector
        boxes = _detector.detectMultiScale(gray, 1.1, 5, minSize=(40, 40))
        if not len(boxes):
            return []
        crops = [
            cv2.resize(gray[y : y + h, x : x + w], (64, 64))
            for x, y, w, h in sorted(boxes, key=lambda b: b[2] * b[3], reverse=True)[:4]
        ]
        if _model is None:
            from tensorflow import keras

            _model = keras.models.load_model(MODEL, compile=False)
        batch = np.stack(crops).astype("float32")[..., None] / 127.5 - 1
        scores = _model([batch], training=False).numpy()
        return [
            {"emotion": LABELS[row.argmax()], "confidence": round(float(row.max()), 4)}
            for row in scores
        ]
