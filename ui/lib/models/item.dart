import 'dart:convert';

@pragma('vm:prefer-inline')
Map<String, dynamic>? _castMap(Map<dynamic, dynamic>? map) =>
    map?.cast<String, dynamic>();

enum MediaType { video, audio }

class MediaItem {
  /// A unique id.
  final String id;

  final int idx;

  final MediaType type;

  /// The title of this media item.
  final String title;

  /// The album this media item belongs to.
  final String? album;

  /// The artist of this media item.
  final String? artist;

  /// The genre of this media item.
  final String? genre;

  /// The duration of this media item.
  Duration duration;

  bool isFavor;

  /// The artwork URI for this media item.
  ///
  /// Supported types of URIs are:
  ///
  ///  * File - file://
  ///  * Network - http:// https:// etc.
  ///  * Android content URIs - content://
  ///
  /// ## Speeding up Android content URI loading
  ///
  /// For Android content:// URIs, the plugin by default uses
  /// `ContentResolver.openFileDescriptor`, which takes the direct URI of an
  /// image.
  ///
  /// On Android API >= 29 there is `ContentResolver.loadThumbnail` function
  /// which takes a URI of some content (for example, a song from `MediaStore`),
  /// and returns a thumbnail for it.
  ///
  /// It is noticeably faster to use this function. You can enable this by
  /// putting a `loadThumbnailUri` key into the [extras]. If `loadThumbnail` is
  /// not available, it will just fallback to using `openFileDescriptor`.
  final String? url;

  /// The HTTP headers to use when sending an HTTP request for [artUri].
  final Map<String, String>? artHeaders;

  /// Whether this is playable (i.e. not a folder).
  final bool? playable;

  /// Override the default title for display purposes.
  final String? displayTitle;

  /// Override the default subtitle for display purposes.
  final String? displaySubtitle;

  /// Override the default description for display purposes.
  final String? displayDescription;

  /// The rating of the media item.
  final int? rating;

  /// Whether this is a live stream.
  final bool? isLive;

  /// A map of additional metadata for the media item.
  ///
  /// The values must be of type `int`, `String`, `bool` or `double`.
  final Map<String, dynamic>? extras;

  /// Creates a [MediaItem].
  ///
  /// The [id] must be unique for each instance.
  MediaItem({
    required this.id,
    required this.idx,
    required this.type,
    required this.title,
    this.album,
    this.artist,
    this.genre,
    this.duration = Duration.zero,
    this.isFavor = false,
    this.url,
    this.artHeaders,
    this.playable = true,
    this.displayTitle,
    this.displaySubtitle,
    this.displayDescription,
    this.rating,
    this.isLive,
    this.extras,
  });

  @override
  int get hashCode => id.hashCode;

  @override
  bool operator ==(Object other) =>
      other.runtimeType == runtimeType && other is MediaItem && other.id == id;

  factory MediaItem.fromJson(Map<String, dynamic> raw) => MediaItem(
        id: raw['id'] as String,
        idx: raw['idx'] as int,
        type: (raw['url'] as String).endsWith("mp3")
            ? MediaType.audio
            : MediaType.video,
        title: raw['title'] as String,
        album: raw['album'] as String?,
        artist: raw['artist'] as String?,
        genre: raw['genre'] as String?,
        duration: raw['duration'] != null
            ? Duration(milliseconds: raw['duration'])
            : Duration.zero,
        url: raw['url'] as String,
        playable: raw['playable'] as bool?,
        displayTitle: raw['displayTitle'] as String?,
        displaySubtitle: raw['displaySubtitle'] as String?,
        displayDescription: raw['displayDescription'] as String?,
        isLive: raw['isLive'] as bool?,
        extras: _castMap(raw['extras'] as Map<dynamic, dynamic>?),
      );

  Map<String, dynamic> toJson() => {
        "id": id,
        "title": title,
        "album": album,
        "artist": artist,
        "genre": genre,
        "duration": duration.inMilliseconds,
        "url": url,
        "playable": playable,
        "displayTitle": displayTitle,
        "displaySubtitle": displaySubtitle,
        "displayDescription": displayDescription,
        "isLive": isLive,
        "extras": extras,
      };

  @override
  String toString() => jsonEncode(toJson()).toString();
}
