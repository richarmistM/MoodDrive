import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import 'package:cached_network_image/cached_network_image.dart';

import '/models/album.dart';
import '/models/artist.dart';
import '/models/item.dart';
import '/models/playlist.dart';

class ImageWidget extends StatelessWidget {
  const ImageWidget({
    super.key,
    this.item,
    this.playlist,
    this.album,
    this.artist,
    required this.size,
    this.isPlayerArtImage = false,
  });
  final MediaItem? item;
  final Playlist? playlist;
  final Album? album;
  final bool isPlayerArtImage;
  final Artist? artist;
  final double size;

  @override
  Widget build(BuildContext context) {
    String imageUrl = item != null
        ? item!.url.toString()
        : playlist != null
            ? playlist!.thumbnailUrl
            : album != null
                ? album!.thumbnailUrl
                : artist != null
                    ? artist!.thumbnailUrl
                    : "";
    String cacheKey = item != null
        ? "${item!.id}_song"
        : playlist != null
            ? "${playlist!.playlistId}_playlist"
            : album != null
                ? "${album!.browseId}_album"
                : artist != null
                    ? "${artist!.browseId}_artist"
                    : "";

    return Container(
      height: size,
      width: size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        shape: artist != null ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: artist != null ? null : BorderRadius.circular(5),
      ),
      child: CachedNetworkImage(
        height: size,
        width: size,
        memCacheHeight: (item != null && !isPlayerArtImage) ? 140 : null,
        //memCacheWidth: (song != null && !isPlayerArtImage)? 140 : null,
        cacheKey: cacheKey,
        imageUrl: imageUrl,
        fit: BoxFit.cover,
        errorWidget: (context, url, error) {
          return Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.secondary,
                shape: artist != null ? BoxShape.circle : BoxShape.rectangle,
                borderRadius: artist != null ? null : BorderRadius.circular(10),
              ),
              child: Image.asset(
                  "assets/icons/empty.png"));
        },
        progressIndicatorBuilder: ((_, __, ___) => Shimmer.fromColors(
            baseColor: Colors.grey[500]!,
            highlightColor: Colors.grey[300]!,
            enabled: true,
            direction: ShimmerDirection.ltr,
            child: Container(
              decoration: BoxDecoration(
                shape: artist != null ? BoxShape.circle : BoxShape.rectangle,
                borderRadius: artist != null ? null : BorderRadius.circular(10),
                color: Colors.white54,
              ),
            ))),
      ),
    );
  }
}
