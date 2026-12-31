import base64
import io
import os
import unittest
from pathlib import Path
from tempfile import TemporaryDirectory
from unittest.mock import MagicMock, patch

from recommend import server


class ApiTests(unittest.TestCase):
    def setUp(self):
        self.client = server.app.test_client()

    def get_data(self, query):
        response = self.client.get("/api/search.json", query_string=query)
        self.assertEqual(response.status_code, 200)
        return response.json["messages"]["data"]["list"]

    def test_search(self):
        tracks = self.get_data({"keyword": "  林子祥 敢爱敢做 "})
        self.assertEqual(tracks[0]["title"], "敢爱敢做")
        self.assertEqual(self.get_data({"text": "MONICA"})[0]["title"], "Monica")
        self.assertEqual(self.get_data({"keyword": "_no_such_track_"}), [])

    def test_library_import(self):
        with TemporaryDirectory() as folder:
            data = Path(folder)
            (data / "music_tag.csv").write_bytes(
                (server.DATA / "music_tag.csv").read_bytes()
            )
            library = data / "library"
            library.mkdir()
            (library / "[0] Artist - Track.mp3").touch()
            (library / "ignored.txt").touch()
            metadata = MagicMock()
            metadata.info.length = 12.5
            metadata.get.return_value = None
            with patch("mutagen.File", return_value=metadata):
                catalog = server.Catalog(data)
            result = catalog.search(playable=True, mood=0)
            self.assertEqual(len(result), 1)
            self.assertEqual(result[0]["title"], "Track")
            self.assertEqual(result[0]["duration"], 12500)
            self.assertEqual(result[0]["mood"], 0)

    def test_limits(self):
        for field, value in [
            ("limit", "-1"),
            ("limit", "501"),
            ("mood", "7"),
            ("text", "x" * 101),
        ]:
            self.assertEqual(
                self.client.get(
                    "/api/search.json", query_string={field: value}
                ).status_code,
                400,
            )

    def test_media_range_and_allowlist(self):
        tracks = self.get_data({"playable": "1"})
        self.assertTrue(all(t["playable"] for t in tracks))
        with self.client.get(
            tracks[0]["url"], headers={"Range": "bytes=0-9"}
        ) as response:
            self.assertEqual(response.status_code, 206)
            self.assertEqual(len(response.data), 10)
        for name in ("access.csv", "playback.csv", "music_tag.csv", "../server.py"):
            self.assertEqual(self.client.get("/data/" + name).status_code, 404)

    def test_catalog(self):
        items = self.client.get("/api/catalog.json").json["messages"]["data"]["list"]
        self.assertEqual(len(items), self.client.get("/api/health").json["tracks"])
        self.assertEqual(len(items), len({item["id"] for item in items}))
        for item in items:
            self.assertEqual(item["playable"], bool(item["url"]))

    def test_invalid_images(self):
        for body in ({}, {"data": "?!"}, {"data": 3}, [], {"data": ""}):
            response = self.client.post("/api/camera.json", json=body)
            self.assertEqual(response.status_code, 400)
        response = self.client.post(
            "/api/camera.json", data="{", content_type="application/json"
        )
        self.assertEqual(response.status_code, 400)
        self.assertEqual(
            self.client.post(
                "/api/camera.json", json={"data": "x" * 6300000}
            ).status_code,
            413,
        )

    @patch.object(server.vision, "recognize", return_value=[])
    def test_no_face(self, recognize):
        response = self.client.post(
            "/api/emotion_recognition",
            data={"image": (io.BytesIO(b"frame"), "upload.png")},
        )
        recognize.assert_called_once_with(b"frame")
        self.assertEqual(response.status_code, 422)
        result = self.client.post("/api/camera.json", json={"data": "YQ=="}).json
        self.assertEqual(result["messages"]["data"]["list"], [])

    @patch.object(
        server.vision,
        "recognize",
        return_value=[{"emotion": "happiness", "confidence": 0.9}],
    )
    def test_ranking(self, recognize):
        response = self.client.post(
            "/api/camera.json", json={"data": base64.b64encode(b"photo").decode()}
        )
        recognize.assert_called_once_with(b"photo")
        data = response.json["messages"]["data"]
        self.assertEqual(data["mood"], 0)
        self.assertEqual(data["list"][0]["mood"], 0)
        self.assertTrue(
            all(
                item["playable"] and item["url"].endswith(".mp3")
                for item in data["list"]
            )
        )

    def test_style_switch(self):
        first = []
        for mood in range(4):
            items = self.client.get(f"/api/playlist.json?mood={mood}").json["messages"][
                "data"
            ]["list"]
            expected = (
                mood
                if any(
                    t["mood"] == mood and t["url"].endswith(".mp3")
                    for t in server.catalog.tracks
                )
                else {0: 2, 2: 0, 1: 3, 3: 1}[mood]
            )
            self.assertEqual(items[0]["mood"], expected)
            first.append(items[0]["url"])
            with self.client.get(
                first[-1], headers={"Range": "bytes=0-127"}
            ) as response:
                self.assertEqual(response.status_code, 206)
                self.assertEqual(response.mimetype, "audio/mpeg")
        self.assertGreaterEqual(len(set(first)), 3)

    def test_four_tagged_tracks(self):
        catalog = server.Catalog()
        catalog.tracks = [
            {"playable": True, "url": f"/data/{i}.mp3", "mood": i, "id": str(i)}
            for i in range(4)
        ]
        for mood in range(4):
            self.assertEqual(catalog.playlist(mood)[0]["mood"], mood)
            self.assertNotEqual(catalog.playlist(mood, str(mood))[0]["mood"], mood)

    @patch.object(
        server.vision,
        "recognize",
        return_value=[{"emotion": "neutral", "confidence": 0.8}],
    )
    def test_changes_current_track(self, recognize):
        first = self.client.post("/api/camera.json", json={"data": "YQ=="}).json[
            "messages"
        ]["data"]["list"][0]
        result = self.client.post(
            "/api/camera.json", json={"data": "YQ==", "current": first["id"]}
        ).json
        self.assertNotEqual(first["id"], result["messages"]["data"]["list"][0]["id"])

    @patch.dict(os.environ, {"MOODDRIVE_LOG": "0"})
    def test_logging(self):
        query = {"uid": "test", "id": "abc", "idx": "1", "time": "0.25"}
        self.assertEqual(
            self.client.get("/api/log.json", query_string=query).status_code, 200
        )
        query["id"] = "abc\nxyz"
        self.assertEqual(
            self.client.get("/api/log.json", query_string=query).status_code, 400
        )

    @unittest.skipUnless(
        os.getenv("TEST_VISION") == "1", "Optional TensorFlow integration test"
    )
    def test_real_inference(self):
        import numpy as np
        from PIL import Image

        sample = io.BytesIO()
        Image.new("L", (80, 80), 128).save(sample, format="PNG")
        detector = MagicMock()
        detector.detectMultiScale.return_value = [(0, 0, 80, 80)]
        with patch.object(server.vision, "_detector", detector):
            result = server.vision.recognize(sample.getvalue())
        self.assertIn(result[0]["emotion"], server.vision.LABELS)
        self.assertTrue(np.isfinite(result[0]["confidence"]))
        self.assertEqual(
            self.client.post("/api/camera.json", json={"data": "YQ=="}).status_code, 400
        )

    @unittest.skipUnless(
        os.getenv("TEST_VISION") == "1" and (server.DATA.parent / "test.jpg").is_file(),
        "Requires an optional local test photo",
    )
    def test_real_photo(self):
        with (server.DATA.parent / "test.jpg").open("rb") as photo:
            result = self.client.post("/api/emotion_recognition", data={"image": photo})
        self.assertEqual(result.status_code, 200)
        self.assertIn(result.json["data"][0]["emotion"], server.vision.LABELS)
        self.assertEqual(
            self.client.post("/api/camera.json", json={"data": "YQ=="}).status_code, 400
        )
