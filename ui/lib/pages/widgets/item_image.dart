import 'package:flutter/material.dart';

import '/models/item.dart';

class ItemImage extends StatelessWidget {
  final MediaItem? item;
  const ItemImage({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
        height: 50,
        width: 50,
        child: item?.type == MediaType.audio
            ? Icon(Icons.music_note)
            : Icon(Icons.movie));
  }
}
