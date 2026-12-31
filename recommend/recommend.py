"""Read the tagged catalogue once and resolve only available media."""

import csv
import re
from hashlib import sha256
from pathlib import Path

import mutagen

DATA = Path(__file__).resolve().parent / "data"
# Configurable product heuristics, not psychological assessments.
MOODS = {
    "happiness": 0,
    "surprise": 2,
    "anger": 3,
    "disgust": 3,
    "fear": 3,
    "sadness": 1,
    "neutral": 3,
}


class Catalog:
    def __init__(self, data=DATA):
        self.tracks = []
        self.files = {}
        with (data / "music_tag.csv").open(encoding="utf-8-sig", newline="") as stream:
            for idx, row in enumerate(csv.DictReader(stream), 1):
                self.tracks.append(
                    {
                        "id": row["ID"],
                        "idx": idx,
                        "title": row["Title"],
                        "artist": row["Artist"],
                        "album": row["Album"],
                        "bitrate": int(row["Bitrate"]),
                        "duration": int(row["Duration"]),
                        "mood": int(row["情感特征"]),
                        "playable": False,
                        "url": "",
                    }
                )
        by_id = {track["id"]: track for track in self.tracks}

        def attach(path, track):
            if not path.is_file() or path.is_symlink():
                return
            key = track["id"] + path.suffix.lower()
            self.files[key] = path
            track.update(url="/data/" + key, playable=True)

        for path in [
            data / "audio.mp3",
            data / "video.mp4",
            *sorted((data / "library").glob("*")),
            *sorted((data / "demo").glob("*.mp3")),
        ]:
            if (
                not path.is_file()
                or path.is_symlink()
                or path.suffix.lower() not in {".mp3", ".mp4"}
            ):
                continue
            if path.stem in by_id:
                attach(path, by_id[path.stem])
                continue
            tag = re.match(r"^\[([0-3])\]\s*", path.stem)
            stem = path.stem[tag.end() :] if tag else path.stem
            artist, _, title = stem.rpartition(" - ")
            track = {
                "id": sha256(path.relative_to(data).as_posix().encode()).hexdigest()[
                    :32
                ],
                "idx": len(self.tracks) + 1,
                "title": "演示视频" if path == data / "video.mp4" else title,
                "artist": artist or "本地媒体",
                "album": "",
                "duration": 0,
                "bitrate": 0,
                "mood": int(tag[1]) if tag else None,
            }
            if path == data / "audio.mp3":
                track["mood"] = 2
            try:
                media = mutagen.File(path, easy=True)
                if media is None:
                    continue
                track["duration"] = round(media.info.length * 1000)
                track["bitrate"] = getattr(media.info, "bitrate", 0)
                for field in ("artist", "title", "album"):
                    if media.get(field):
                        track[field] = str(media[field][0])
            except (mutagen.MutagenError, OSError, ValueError):
                continue
            attach(path, track)
            self.tracks.append(track)

    def playlist(self, mood, current_id=""):
        # Prefer an exact mood, then a related style. Never play placeholder URLs.
        related = {0: 2, 1: 3, 2: 0, 3: 1}
        audio = [t for t in self.tracks if t["playable"] and t["url"].endswith(".mp3")]
        preferred = [t for t in audio if t["mood"] == mood]
        secondary = [t for t in audio if t["mood"] == related[mood]]
        queue = preferred + secondary or audio
        if len(queue) > 1 and queue[0]["id"] == current_id:
            queue.append(queue.pop(0))
        return queue[:50]

    def search(self, text="", mood=None, playable=False, limit=20):
        words = text.casefold().split()
        matches = []
        for track in self.tracks:
            if playable and not track["playable"]:
                continue
            fields = [track[key].casefold() for key in ("title", "artist", "album")]
            if all(any(word in field for field in fields) for word in words):
                matches.append(track)
        matches.sort(
            key=lambda t: (
                mood is not None and t["mood"] != mood,
                t["title"].casefold() != text.casefold(),
                not t["playable"],
                t["idx"],
            )
        )
        return matches[:limit]
