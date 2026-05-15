import 'dart:async';

import 'package:audio_service/audio_service.dart' as audio_service;
import 'package:audio_session/audio_session.dart';
import 'package:just_audio/just_audio.dart';
import 'package:rxdart/rxdart.dart';

import '../models/song_model.dart';

class AudioPlayerService extends audio_service.BaseAudioHandler
    with audio_service.SeekHandler {
  final AudioPlayer _audioPlayer = AudioPlayer();
  StreamSubscription<PlaybackEvent>? _playbackEventSubscription;

  AudioPlayerService() {
    _init();
  }

  Future<void> _init() async {
    final session = await AudioSession.instance;
    await session.configure(const AudioSessionConfiguration.music());

    _playbackEventSubscription = _audioPlayer.playbackEventStream.listen(
      _broadcastPlaybackState,
    );
  }

  Stream<Duration> get positionStream => _audioPlayer.positionStream;
  Stream<Duration?> get durationStream => _audioPlayer.durationStream;
  Stream<PlayerState> get playerStateStream => _audioPlayer.playerStateStream;
  Stream<bool> get playingStream => _audioPlayer.playingStream;
  Stream<ProcessingState> get processingStateStream =>
      _audioPlayer.processingStateStream;

  Duration get currentPosition => _audioPlayer.position;
  Duration? get currentDuration => _audioPlayer.duration;
  bool get isPlaying => _audioPlayer.playing;

  Stream<AppPlaybackState> get appPlaybackStateStream {
    return Rx.combineLatest3<Duration, Duration?, bool, AppPlaybackState>(
      positionStream,
      durationStream,
      playingStream,
      (position, duration, isPlaying) => AppPlaybackState(
        position: position,
        duration: duration ?? Duration.zero,
        isPlaying: isPlaying,
      ),
    );
  }

  Future<void> loadSong(SongModel song) async {
    try {
      final item = audio_service.MediaItem(
        id: song.filePath,
        title: song.title,
        artist: song.artist,
        album: song.album,
        duration: song.duration,
        artUri: song.albumArt == null ? null : Uri.file(song.albumArt!),
      );

      mediaItem.add(item);
      queue.add([item]);
      await _audioPlayer.setFilePath(song.filePath);
    } catch (e) {
      throw Exception('Lỗi khi tải bài hát: $e');
    }
  }

  Future<void> loadAudio(String filePath) async {
    await _audioPlayer.setFilePath(filePath);
  }

  @override
  Future<void> play() async {
    await _audioPlayer.play();
  }

  @override
  Future<void> pause() async {
    await _audioPlayer.pause();
  }

  @override
  Future<void> stop() async {
    await _audioPlayer.stop();
    await super.stop();
  }

  @override
  Future<void> seek(Duration position) async {
    await _audioPlayer.seek(position);
  }

  @override
  Future<void> skipToNext() async {
    customEvent.add('skipToNext');
  }

  @override
  Future<void> skipToPrevious() async {
    customEvent.add('skipToPrevious');
  }

  Future<void> setVolume(double volume) async {
    await _audioPlayer.setVolume(volume.clamp(0.0, 1.0).toDouble());
  }

  Future<void> setSpeed(double speed) async {
    await _audioPlayer.setSpeed(speed);
  }

  Future<void> setLoopMode(LoopMode loopMode) async {
    await _audioPlayer.setLoopMode(loopMode);
  }

  void _broadcastPlaybackState(PlaybackEvent event) {
    playbackState.add(
      playbackState.value.copyWith(
        controls: [
          audio_service.MediaControl.skipToPrevious,
          _audioPlayer.playing
              ? audio_service.MediaControl.pause
              : audio_service.MediaControl.play,
          audio_service.MediaControl.skipToNext,
          audio_service.MediaControl.stop,
        ],
        androidCompactActionIndices: const [0, 1, 2],
        systemActions: const {
          audio_service.MediaAction.seek,
          audio_service.MediaAction.seekBackward,
          audio_service.MediaAction.seekForward,
        },
        processingState: _mapProcessingState(_audioPlayer.processingState),
        playing: _audioPlayer.playing,
        updatePosition: _audioPlayer.position,
        bufferedPosition: _audioPlayer.bufferedPosition,
        speed: _audioPlayer.speed,
        queueIndex: 0,
      ),
    );
  }

  audio_service.AudioProcessingState _mapProcessingState(
    ProcessingState state,
  ) {
    switch (state) {
      case ProcessingState.idle:
        return audio_service.AudioProcessingState.idle;
      case ProcessingState.loading:
        return audio_service.AudioProcessingState.loading;
      case ProcessingState.buffering:
        return audio_service.AudioProcessingState.buffering;
      case ProcessingState.ready:
        return audio_service.AudioProcessingState.ready;
      case ProcessingState.completed:
        return audio_service.AudioProcessingState.completed;
    }
  }

  void dispose() {
    _playbackEventSubscription?.cancel();
    _audioPlayer.dispose();
  }
}

class AppPlaybackState {
  final Duration position;
  final Duration duration;
  final bool isPlaying;

  AppPlaybackState({
    required this.position,
    required this.duration,
    required this.isPlaying,
  });

  double get progress {
    if (duration.inMilliseconds > 0) {
      return position.inMilliseconds / duration.inMilliseconds;
    }
    return 0.0;
  }
}
