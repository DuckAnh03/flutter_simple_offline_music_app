import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

import '../models/playlist_model.dart';
import '../models/song_model.dart';
import '../services/audio_player_service.dart';
import '../services/storage_service.dart';

class AudioProvider extends ChangeNotifier {
  final AudioPlayerService _audioService;
  final StorageService _storageService;

  final Random _random = Random();
  StreamSubscription<ProcessingState>? _processingSubscription;
  StreamSubscription<dynamic>? _mediaControlSubscription;
  StreamSubscription<Duration>? _positionSubscription;

  List<SongModel> _playlist = [];
  List<PlaylistModel> _userPlaylists = [];
  int _currentIndex = 0;
  bool _isShuffleEnabled = false;
  LoopMode _loopMode = LoopMode.off;
  double _volume = 1.0;
  bool _isHandlingCompletion = false;
  bool _isRestoringPlayback = false;
  int _lastSavedPositionSecond = -1;

  AudioProvider(this._audioService, this._storageService) {
    _init();
    _listenToPlayerEvents();
  }

  List<SongModel> get playlist => _playlist;
  List<PlaylistModel> get userPlaylists => _userPlaylists;
  int get currentIndex => _currentIndex;
  SongModel? get currentSong =>
      _playlist.isEmpty ? null : _playlist[_currentIndex];
  bool get isShuffleEnabled => _isShuffleEnabled;
  LoopMode get loopMode => _loopMode;
  double get volume => _volume;

  Stream<Duration> get positionStream => _audioService.positionStream;
  Stream<Duration?> get durationStream => _audioService.durationStream;
  Stream<bool> get playingStream => _audioService.playingStream;
  Stream<AppPlaybackState> get playbackStateStream =>
      _audioService.appPlaybackStateStream;

  Future<void> _init() async {
    _userPlaylists = await _storageService.getPlaylists();
    _isShuffleEnabled = await _storageService.getShuffleState();

    final repeatMode = await _storageService.getRepeatMode();
    final safeRepeatMode = repeatMode
        .clamp(0, LoopMode.values.length - 1)
        .toInt();
    _loopMode = LoopMode.values[safeRepeatMode];
    await _applyLoopMode();

    final volume = await _storageService.getVolume();
    _volume = volume;
    await _audioService.setVolume(_volume);
    notifyListeners();
  }

  void _listenToPlayerEvents() {
    _processingSubscription = _audioService.processingStateStream.listen((
      state,
    ) async {
      if (state != ProcessingState.completed || _isHandlingCompletion) return;
      _isHandlingCompletion = true;
      try {
        await _handleSongCompleted();
      } finally {
        _isHandlingCompletion = false;
      }
    });

    _mediaControlSubscription = _audioService.customEvent.listen((event) {
      if (event == 'skipToNext') {
        next();
      } else if (event == 'skipToPrevious') {
        previous();
      }
    });

    _positionSubscription = _audioService.positionStream.listen((position) {
      final second = position.inSeconds;
      if (currentSong == null ||
          second == _lastSavedPositionSecond ||
          second % 5 != 0) {
        return;
      }
      _lastSavedPositionSecond = second;
      _storageService.savePlaybackPosition(position);
    });
  }

  Future<void> setPlaylist(List<SongModel> songs, int startIndex) async {
    if (songs.isEmpty) return;
    _playlist = songs;
    _currentIndex = startIndex.clamp(0, songs.length - 1).toInt();
    notifyListeners();
    await _storageService.savePlaybackQueue(_playlist, _currentIndex);
    await _playSongAtIndex(_currentIndex);
  }

  Future<void> restorePlaybackState(List<SongModel> allSongs) async {
    if (_isRestoringPlayback || _playlist.isNotEmpty || allSongs.isEmpty) {
      return;
    }

    _isRestoringPlayback = true;
    try {
      final queueIds = await _storageService.getPlaybackQueueIds();
      if (queueIds.isEmpty) return;

      final songById = {for (final song in allSongs) song.id: song};
      final restoredQueue = queueIds
          .map((id) => songById[id])
          .whereType<SongModel>()
          .toList();
      if (restoredQueue.isEmpty) return;

      final restoredIndex = (await _storageService.getPlaybackIndex()).clamp(
        0,
        restoredQueue.length - 1,
      ).toInt();
      final restoredPosition = await _storageService.getPlaybackPosition();

      _playlist = restoredQueue;
      _currentIndex = restoredIndex;
      notifyListeners();

      await _audioService.loadSong(_playlist[_currentIndex]);
      if (restoredPosition > Duration.zero) {
        await _audioService.seek(restoredPosition);
      }
    } catch (e) {
      debugPrint('Error restoring playback state: $e');
    } finally {
      _isRestoringPlayback = false;
    }
  }

  Future<void> playSongFromId(List<SongModel> songs, String songId) async {
    final index = songs.indexWhere((song) => song.id == songId);
    if (index == -1) return;
    await setPlaylist(songs, index);
  }

  Future<void> _playSongAtIndex(int index) async {
    if (index < 0 || index >= _playlist.length) return;

    _currentIndex = index;
    final song = _playlist[index];
    notifyListeners();

    try {
      await _audioService.loadSong(song);
      await _storageService.savePlaybackPosition(Duration.zero);
      await _audioService.play();
      await _storageService.saveLastPlayed(song.id);
      await _storageService.savePlaybackQueue(_playlist, _currentIndex);
    } catch (e) {
      debugPrint('Error playing song: $e');
    }

    notifyListeners();
  }

  Future<void> playPause() async {
    if (_audioService.isPlaying) {
      await _storageService.savePlaybackPosition(_audioService.currentPosition);
      await _audioService.pause();
    } else {
      await _audioService.play();
    }
    notifyListeners();
  }

  Future<void> next() async {
    if (_playlist.isEmpty) return;
    await _storageService.savePlaybackPosition(_audioService.currentPosition);
    if (_isShuffleEnabled) {
      _currentIndex = _getRandomIndex();
    } else {
      _currentIndex = (_currentIndex + 1) % _playlist.length;
    }
    await _playSongAtIndex(_currentIndex);
  }

  Future<void> previous() async {
    if (_playlist.isEmpty) return;
    await _storageService.savePlaybackPosition(_audioService.currentPosition);
    if (_audioService.currentPosition.inSeconds > 3) {
      await _audioService.seek(Duration.zero);
      return;
    }

    if (_isShuffleEnabled) {
      _currentIndex = _getRandomIndex();
    } else {
      _currentIndex =
          (_currentIndex - 1 + _playlist.length) % _playlist.length;
    }
    await _playSongAtIndex(_currentIndex);
  }

  Future<void> seek(Duration position) async {
    await _audioService.seek(position);
    await _storageService.savePlaybackPosition(position);
  }

  Future<void> toggleShuffle() async {
    _isShuffleEnabled = !_isShuffleEnabled;
    await _storageService.saveShuffleState(_isShuffleEnabled);
    notifyListeners();
  }

  Future<void> toggleRepeat() async {
    switch (_loopMode) {
      case LoopMode.off:
        _loopMode = LoopMode.all;
        break;
      case LoopMode.all:
        _loopMode = LoopMode.one;
        break;
      case LoopMode.one:
        _loopMode = LoopMode.off;
        break;
      default:
        _loopMode = LoopMode.off;
    }

    await _applyLoopMode();
    await _storageService.saveRepeatMode(_loopMode.index);
    notifyListeners();
  }

  Future<void> setVolume(double volume) async {
    _volume = volume.clamp(0.0, 1.0).toDouble();
    await _audioService.setVolume(_volume);
    await _storageService.saveVolume(_volume);
    notifyListeners();
  }

  Future<void> createPlaylist(String name) async {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) return;

    final now = DateTime.now();
    _userPlaylists = [
      ..._userPlaylists,
      PlaylistModel(
        id: now.microsecondsSinceEpoch.toString(),
        name: trimmedName,
        songIds: const [],
        createdAt: now,
        updatedAt: now,
      ),
    ];
    await _storageService.savePlaylists(_userPlaylists);
    notifyListeners();
  }

  Future<void> deletePlaylist(String playlistId) async {
    _userPlaylists = _userPlaylists
        .where((playlist) => playlist.id != playlistId)
        .toList();
    await _storageService.savePlaylists(_userPlaylists);
    notifyListeners();
  }

  Future<void> addSongToPlaylist(String playlistId, SongModel song) async {
    _userPlaylists = _userPlaylists.map((playlist) {
      if (playlist.id != playlistId || playlist.songIds.contains(song.id)) {
        return playlist;
      }
      return playlist.copyWith(
        songIds: [...playlist.songIds, song.id],
        coverImage: playlist.coverImage ?? song.albumArt,
      );
    }).toList();
    await _storageService.savePlaylists(_userPlaylists);
    notifyListeners();
  }

  Future<void> removeSongFromPlaylist(
    String playlistId,
    String songId,
  ) async {
    _userPlaylists = _userPlaylists.map((playlist) {
      if (playlist.id != playlistId) return playlist;
      return playlist.copyWith(
        songIds: playlist.songIds.where((id) => id != songId).toList(),
      );
    }).toList();
    await _storageService.savePlaylists(_userPlaylists);
    notifyListeners();
  }

  List<SongModel> songsForPlaylist(
    PlaylistModel playlist,
    List<SongModel> allSongs,
  ) {
    final songById = {for (final song in allSongs) song.id: song};
    return playlist.songIds
        .map((id) => songById[id])
        .whereType<SongModel>()
        .toList();
  }

  Future<void> _handleSongCompleted() async {
    if (_playlist.isEmpty || _loopMode == LoopMode.one) return;

    final isLastSong = _currentIndex >= _playlist.length - 1;
    if (_loopMode == LoopMode.off && isLastSong) {
      await _audioService.pause();
      await _audioService.seek(Duration.zero);
      return;
    }

    await next();
  }

  Future<void> _applyLoopMode() {
    return _audioService.setLoopMode(
      _loopMode == LoopMode.one ? LoopMode.one : LoopMode.off,
    );
  }

  int _getRandomIndex() {
    if (_playlist.length <= 1) return 0;

    int randomIndex;
    do {
      randomIndex = _random.nextInt(_playlist.length);
    } while (randomIndex == _currentIndex);
    return randomIndex;
  }

  @override
  void dispose() {
    _processingSubscription?.cancel();
    _mediaControlSubscription?.cancel();
    _positionSubscription?.cancel();
    _audioService.dispose();
    super.dispose();
  }
}
