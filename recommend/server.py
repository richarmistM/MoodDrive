"""MoodDrive local HTTP API and player."""

import base64
import os
import re
from importlib.util import find_spec
from io import BytesIO
from threading import Lock
from time import perf_counter

from flask import Flask, Request, abort, g, request, send_file
from flask_cors import CORS
from waitress import serve
from werkzeug.exceptions import HTTPException

if __package__:
    from . import vision
    from .recommend import DATA, MOODS, Catalog
else:
    import vision

    from recommend import DATA, MOODS, Catalog


class MemoryRequest(Request):
    def _get_file_stream(self, *args, **kwargs):
        return BytesIO()


app = Flask(
    "mooddrive",
    root_path=str(DATA.parent),
    static_folder="web",
    static_url_path="/assets",
)
app.request_class = MemoryRequest
app.config["MAX_FORM_PARTS"] = 4
app.config["MAX_CONTENT_LENGTH"] = 6 * 1024 * 1024
CORS(app, origins=["http://localhost:3000", "http://127.0.0.1:3000"])
catalog = Catalog()
log_lock = Lock()


@app.before_request
def start():
    g.started = perf_counter()


@app.after_request
def headers(response):
    response.headers["X-Content-Type-Options"] = "nosniff"
    response.headers["Permissions-Policy"] = "camera=(self), microphone=()"
    if request.path.startswith("/api/"):
        response.cache_control.no_store = True
    return response


@app.errorhandler(Exception)
def error(exc):
    if isinstance(exc, HTTPException):
        code, message = exc.code, exc.description
    else:
        app.logger.exception("Request failed")
        code, message = 500, "Internal server error"
    return {
        "code": code,
        "message": message,
        "messages": {"error": {"code": str(code), "message": message}},
    }, code


def results(items, **extra):
    ms = round((perf_counter() - g.started) * 1000)
    return {
        "code": 200,
        "messages": {
            "data": {"time": str(ms), "totals": len(items), "list": items, **extra}
        },
    }


@app.get("/")
@app.get("/player/")
def player():
    return app.send_static_file("index.html")


@app.get("/data/<name>")
def media(name):
    if name not in catalog.files:
        abort(404)
    return send_file(catalog.files[name], conditional=True)


@app.get("/api/health")
def health():
    available = vision.MODEL.is_file() and all(
        find_spec(name) for name in ("cv2", "tensorflow", "PIL")
    )
    return {
        "name": "MoodDrive",
        "playlistVersion": 1,
        "tracks": len(catalog.tracks),
        "playable": len(catalog.files),
        "visionInstalled": available,
    }


@app.get("/api/catalog.json")
def library():
    return results(catalog.search(limit=len(catalog.tracks)))


@app.get("/api/playlist.json")
def playlist():
    mood = request.args.get("mood")
    if mood not in ("0", "1", "2", "3"):
        abort(400, "Invalid mood")
    return results(
        catalog.playlist(int(mood), request.args.get("current", "")), mood=int(mood)
    )


@app.get("/api/search.json")
def search():
    args = request.args
    text = (args.get("keyword") or args.get("text", "")).strip()
    mood = args.get("mood", "")
    limit = args.get("limit", "20")
    if (
        len(text) > 100
        or mood not in ("", "0", "1", "2", "3")
        or not re.fullmatch(r"[0-9]{1,3}", limit)
        or not 1 <= int(limit) <= 500
    ):
        abort(400, "Invalid search parameters")
    return results(
        catalog.search(
            text, int(mood) if mood else None, args.get("playable") == "1", int(limit)
        )
    )


@app.get("/api/log.json")
def log():
    fields = [request.args.get(key, "") for key in ("uid", "id", "idx", "time")]
    if not (
        all(re.fullmatch(r"[a-zA-Z0-9_]{1,64}", s) for s in fields[:2])
        and re.fullmatch(r"[0-9]{1,9}", fields[2])
        and re.fullmatch(r"(0(\.\d{1,6})?|1(\.0{1,6})?)", fields[3])
    ):
        abort(400, "Invalid playback record")
    if os.getenv("MOODDRIVE_LOG") == "1":
        with log_lock, (DATA / "playback.csv").open("a", encoding="utf8") as stream:
            stream.write(",".join(fields) + "\n")
    return results([])


@app.post("/api/emotion_recognition")
@app.post("/api/camera.json")
def camera():
    upload = request.path.endswith("emotion_recognition")
    if upload:
        if request.mimetype != "multipart/form-data":
            abort(415, "Expected multipart image")
        image = request.files.get("image")
        raw = image.read() if image else None
    else:
        body = request.get_json()
        if not isinstance(body, dict) or not isinstance(body.get("data"), str):
            abort(400, "Missing data")
        try:
            raw = base64.b64decode(body["data"], validate=True)
        except ValueError:
            abort(400, "Invalid base64")
    if not raw:
        abort(400, "Missing image")
    try:
        faces = vision.recognize(raw)
    except vision.InvalidImage as exc:
        abort(400, str(exc))
    except (ImportError, OSError, RuntimeError):
        app.logger.exception("Vision unavailable")
        abort(503, "Vision model or dependencies unavailable")
    if upload:
        if not faces:
            abort(422, "No face detected")
        return {"code": 200, "message": "Success", "data": faces}
    if not faces:
        return results([], faces=[])
    mood = MOODS[faces[0]["emotion"]]
    return results(
        catalog.playlist(mood, body.get("current", "")), faces=faces, mood=mood
    )


if __name__ == "__main__":
    port = int(os.getenv("PORT", "8080"))
    print(f"MoodDrive  http://127.0.0.1:{port}", flush=True)
    serve(
        app,
        host=os.getenv("HOST", "127.0.0.1"),
        port=port,
        max_request_body_size=7 * 1024 * 1024,
        inbuf_overflow=7 * 1024 * 1024,
    )
