import 'package:file_picker/file_picker.dart';
import 'package:on_audio_query/on_audio_query.dart' hide SongModel;

import '../models/song_model.dart';

class PlaylistService {
  final OnAudioQuery _audioQuery = OnAudioQuery();

  Future<List<SongModel>> getAllSongs() async {
    try {
      final audioList = await _audioQuery.querySongs(
        sortType: SongSortType.TITLE,
        orderType: OrderType.ASC_OR_SMALLER,
        uriType: UriType.EXTERNAL,
        ignoreCase: true,
      );

      return audioList.map((audio) => SongModel.fromAudioQuery(audio)).toList();
    } catch (e) {
      throw Exception('Lỗi khi tải danh sách bài hát: $e');
    }
  }

  Future<List<SongModel>> getSongsByArtist(String artist) async {
    final allSongs = await getAllSongs();
    return allSongs.where((song) => song.artist == artist).toList();
  }

  Future<List<SongModel>> getSongsByAlbum(String album) async {
    final allSongs = await getAllSongs();
    return allSongs.where((song) => song.album == album).toList();
  }

  Future<List<SongModel>> searchSongs(String query) async {
    final allSongs = await getAllSongs();
    final lowerQuery = query.toLowerCase();

    return allSongs.where((song) {
      return song.title.toLowerCase().contains(lowerQuery) ||
          song.artist.toLowerCase().contains(lowerQuery) ||
          (song.album?.toLowerCase().contains(lowerQuery) ?? false);
    }).toList();
  }

  Future<List<SongModel>> pickAudioFiles() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.audio,
      allowMultiple: true,
    );

    if (result == null) return [];

    return result.files
        .where((file) => file.path != null)
        .map(
          (file) => SongModel(
            id: file.path!,
            title: _titleFromFileName(file.name),
            artist: 'Nghệ sĩ không xác định',
            filePath: file.path!,
            fileSize: file.size,
          ),
        )
        .toList();
  }

  String _titleFromFileName(String fileName) {
    final dotIndex = fileName.lastIndexOf('.');
    if (dotIndex <= 0) return fileName;
    return fileName.substring(0, dotIndex);
  }
}
