import 'dart:io';

import 'package:flutter/material.dart';
import 'package:on_audio_query/on_audio_query.dart' hide SongModel;

import '../models/song_model.dart';

class AlbumArt extends StatelessWidget {
  final SongModel song;
  final double size;
  final double borderRadius;
  final IconData fallbackIcon;

  const AlbumArt({
    super.key,
    required this.song,
    required this.size,
    this.borderRadius = 8,
    this.fallbackIcon = Icons.music_note,
  });

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      width: size,
      height: size,
      color: const Color(0xFF282828),
      child: Icon(fallbackIcon, color: Colors.grey, size: size * 0.4),
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: SizedBox(
        width: size,
        height: size,
        child: _buildArtwork(fallback),
      ),
    );
  }

  Widget _buildArtwork(Widget fallback) {
    if (song.audioId != null) {
      return QueryArtworkWidget(
        id: song.audioId!,
        type: ArtworkType.AUDIO,
        artworkFit: BoxFit.cover,
        nullArtworkWidget: fallback,
      );
    }

    if (song.albumArt != null && File(song.albumArt!).existsSync()) {
      return Image.file(File(song.albumArt!), fit: BoxFit.cover);
    }

    return fallback;
  }
}
