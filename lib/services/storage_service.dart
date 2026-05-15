import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/playlist_model.dart';
import '../models/song_model.dart';

class StorageService {
  static const String _playlistsKey = 'playlists';
  static const String _lastPlayedKey = 'last_played';
  static const String _shuffleKey = 'shuffle_enabled';
  static const String _repeatKey = 'repeat_mode';
  static const String _volumeKey = 'volume';
  static const String _importedSongsKey = 'imported_songs';
  static const String _playbackQueueKey = 'playback_queue';
  static const String _playbackIndexKey = 'playback_index';
  static const String _playbackPositionKey = 'playback_position';

  // Save playlists
  Future<void> savePlaylists(List<PlaylistModel> playlists) async {
    final prefs = await SharedPreferences.getInstance();
    final playlistsJson = playlists.map((p) => p.toJson()).toList();
    await prefs.setString(_playlistsKey, json.encode(playlistsJson));
  }

  // Get playlists
  Future<List<PlaylistModel>> getPlaylists() async {
    final prefs = await SharedPreferences.getInstance();
    final playlistsString = prefs.getString(_playlistsKey);

    if (playlistsString != null) {
      final List<dynamic> playlistsJson = json.decode(playlistsString);
      return playlistsJson
          .map((json) => PlaylistModel.fromJson(json))
          .toList();
    }

    return [];
  }

  // Save last played song
  Future<void> saveLastPlayed(String songId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_lastPlayedKey, songId);
  }

  // Get last played song
  Future<String?> getLastPlayed() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_lastPlayedKey);
  }

  // Save shuffle state
  Future<void> saveShuffleState(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_shuffleKey, enabled);
  }

  // Get shuffle state
  Future<bool> getShuffleState() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_shuffleKey) ?? false;
  }

  // Save repeat mode (0: off, 1: all, 2: one)
  Future<void> saveRepeatMode(int mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_repeatKey, mode);
  }

  // Get repeat mode
  Future<int> getRepeatMode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_repeatKey) ?? 0;
  }

  // Save volume
  Future<void> saveVolume(double volume) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_volumeKey, volume);
  }

  // Get volume
  Future<double> getVolume() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getDouble(_volumeKey) ?? 1.0;
  }

  Future<void> saveImportedSongs(List<SongModel> songs) async {
    final prefs = await SharedPreferences.getInstance();
    final songsJson = songs.map((song) => song.toJson()).toList();
    await prefs.setString(_importedSongsKey, json.encode(songsJson));
  }

  Future<List<SongModel>> getImportedSongs() async {
    final prefs = await SharedPreferences.getInstance();
    final songsString = prefs.getString(_importedSongsKey);
    if (songsString == null) return [];

    final List<dynamic> songsJson = json.decode(songsString);
    return songsJson.map((json) => SongModel.fromJson(json)).toList();
  }

  Future<void> savePlaybackQueue(List<SongModel> songs, int index) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _playbackQueueKey,
      songs.map((song) => song.id).toList(),
    );
    await prefs.setInt(_playbackIndexKey, index);
  }

  Future<List<String>> getPlaybackQueueIds() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_playbackQueueKey) ?? [];
  }

  Future<int> getPlaybackIndex() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_playbackIndexKey) ?? 0;
  }

  Future<void> savePlaybackPosition(Duration position) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_playbackPositionKey, position.inMilliseconds);
  }

  Future<Duration> getPlaybackPosition() async {
    final prefs = await SharedPreferences.getInstance();
    return Duration(milliseconds: prefs.getInt(_playbackPositionKey) ?? 0);
  }
}
