import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import '../providers/audio_provider.dart';

class PlayerControls extends StatelessWidget {
  final AudioProvider provider;

  const PlayerControls({required this.provider});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Secondary controls (shuffle, repeat)
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            IconButton(
              tooltip: 'Phát ngẫu nhiên',
              icon: Icon(
                Icons.shuffle,
                color: provider.isShuffleEnabled
                    ? const Color(0xFF1DB954)
                    : Colors.grey,
              ),
              onPressed: () {
                provider.toggleShuffle();
              },
            ),
            const SizedBox(width: 40),
            _buildRepeatButton(),
          ],
        ),

        const SizedBox(height: 20),

        // Main controls
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            IconButton(
              tooltip: 'Bài trước',
              icon: const Icon(
                Icons.skip_previous,
                color: Colors.white,
                size: 40,
              ),
              onPressed: () {
                provider.previous();
              },
            ),

            StreamBuilder<bool>(
              stream: provider.playingStream,
              builder: (context, snapshot) {
                final isPlaying = snapshot.data ?? false;
                return Container(
                  width: 70,
                  height: 70,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(0xFF1DB954),
                  ),
                  child: IconButton(
                    tooltip: isPlaying ? 'Tạm dừng' : 'Phát',
                    icon: Icon(
                      isPlaying ? Icons.pause : Icons.play_arrow,
                      color: Colors.white,
                      size: 40,
                    ),
                    onPressed: () {
                      provider.playPause();
                    },
                  ),
                );
              },
            ),

            IconButton(
              tooltip: 'Bài tiếp theo',
              icon: const Icon(Icons.skip_next, color: Colors.white, size: 40),
              onPressed: () {
                provider.next();
              },
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildRepeatButton() {
    // FIX: khởi tạo giá trị mặc định để tránh lỗi "must be assigned"
    IconData icon = Icons.repeat;
    Color color = Colors.grey;

    switch (provider.loopMode) {
      case LoopMode.off:
        icon = Icons.repeat;
        color = Colors.grey;
        break;
      case LoopMode.all:
        icon = Icons.repeat;
        color = const Color(0xFF1DB954);
        break;
      case LoopMode.one:
        icon = Icons.repeat_one;
        color = const Color(0xFF1DB954);
        break;
      default:
        icon = Icons.repeat;
        color = Colors.grey;
    }

    return IconButton(
      tooltip: 'Lặp lại',
      icon: Icon(icon, color: color),
      onPressed: () {
        provider.toggleRepeat();
      },
    );
  }
}
