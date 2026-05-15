import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/song_model.dart';
import '../providers/audio_provider.dart';
import '../services/audio_player_service.dart';
import '../widgets/album_art.dart';
import '../widgets/player_controls.dart';
import '../widgets/progress_bar.dart';

class NowPlayingScreen extends StatefulWidget {
  const NowPlayingScreen({super.key});

  @override
  State<NowPlayingScreen> createState() => _NowPlayingScreenState();
}

class _NowPlayingScreenState extends State<NowPlayingScreen> {
  bool _showVolumeSlider = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF191414),
      body: Consumer<AudioProvider>(
        builder: (context, provider, child) {
          final song = provider.currentSong;

          if (song == null) {
            return const Center(
              child: Text(
                'Không có bài hát nào đang phát',
                style: TextStyle(color: Colors.white),
              ),
            );
          }

          return SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isCompact = constraints.maxHeight < 700;
                final albumSize = (constraints.maxHeight * 0.36).clamp(
                  180.0,
                  isCompact ? 240.0 : 300.0,
                );
                final gap = isCompact ? 12.0 : 20.0;

                return Column(
                  children: [
                    _buildAppBar(context),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Column(
                          children: [
                            SizedBox(height: isCompact ? 4 : 12),
                            _buildAlbumArt(song, albumSize),
                            SizedBox(height: gap),
                            _buildSongInfo(song, isCompact: isCompact),
                            SizedBox(height: gap),
                            StreamBuilder<AppPlaybackState>(
                              stream: provider.playbackStateStream,
                              builder: (context, snapshot) {
                                final state = snapshot.data;
                                return ProgressBar(
                                  position: state?.position ?? Duration.zero,
                                  duration: state?.duration ?? Duration.zero,
                                  onSeek: provider.seek,
                                );
                              },
                            ),
                            SizedBox(height: isCompact ? 8 : 14),
                            Expanded(
                              child: Center(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: SizedBox(
                                    width: constraints.maxWidth - 48,
                                    child: PlayerControls(provider: provider),
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(height: isCompact ? 6 : 10),
                            _buildVolumeControl(provider),
                            SizedBox(height: isCompact ? 8 : 16),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildAppBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: SizedBox(
        height: 48,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              icon: const Icon(
                Icons.keyboard_arrow_down,
                color: Colors.white,
                size: 32,
              ),
              onPressed: () => Navigator.pop(context),
            ),
            const Text(
              'Đang phát',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(width: 48),
          ],
        ),
      ),
    );
  }

  Widget _buildAlbumArt(SongModel song, double size) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.5),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: AlbumArt(song: song, size: size, borderRadius: 8),
    );
  }

  Widget _buildSongInfo(SongModel song, {required bool isCompact}) {
    return Column(
      children: [
        Text(
          song.title,
          style: TextStyle(
            color: Colors.white,
            fontSize: isCompact ? 20 : 24,
            fontWeight: FontWeight.bold,
          ),
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 6),
        Text(
          song.artist,
          style: TextStyle(color: Colors.grey, fontSize: isCompact ? 14 : 16),
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }

  Widget _buildVolumeControl(AudioProvider provider) {
    final volume = provider.volume.clamp(0.0, 1.0).toDouble();
    final volumeIcon = volume == 0
        ? Icons.volume_off
        : volume < 0.5
        ? Icons.volume_down
        : Icons.volume_up;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
      height: 48,
      padding: EdgeInsets.symmetric(horizontal: _showVolumeSlider ? 8 : 0),
      decoration: BoxDecoration(
        color: _showVolumeSlider
            ? Colors.white.withValues(alpha: 0.08)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        mainAxisSize: _showVolumeSlider ? MainAxisSize.max : MainAxisSize.min,
        children: [
          IconButton(
            tooltip: 'Âm lượng',
            icon: Icon(volumeIcon, color: Colors.white),
            onPressed: () {
              setState(() {
                _showVolumeSlider = !_showVolumeSlider;
              });
            },
          ),
          if (_showVolumeSlider)
            Expanded(
              child: SliderTheme(
                data: SliderThemeData(
                  trackHeight: 3,
                  thumbShape: const RoundSliderThumbShape(
                    enabledThumbRadius: 6,
                  ),
                  overlayShape: const RoundSliderOverlayShape(
                    overlayRadius: 14,
                  ),
                  activeTrackColor: const Color(0xFF1DB954),
                  inactiveTrackColor: Colors.grey[800],
                  thumbColor: Colors.white,
                  overlayColor: const Color(0xFF1DB954).withValues(alpha: 0.25),
                ),
                child: Slider(
                  value: volume,
                  min: 0,
                  max: 1,
                  onChanged: provider.setVolume,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
