import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';

import '../models/playlist_model.dart';
import '../models/song_model.dart';
import '../providers/audio_provider.dart';
import '../services/permission_service.dart';
import '../services/playlist_service.dart';
import '../services/storage_service.dart';
import '../widgets/mini_player.dart';
import '../widgets/song_tile.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  final PlaylistService _playlistService = PlaylistService();
  final PermissionService _permissionService = PermissionService();
  final StorageService _storageService = StorageService();
  final TextEditingController _searchController = TextEditingController();

  List<SongModel> _deviceSongs = [];
  List<SongModel> _pickedSongs = [];
  bool _isLoading = true;
  bool _hasPermission = false;
  int _selectedTab = 0;
  String _query = '';

  List<SongModel> get _allSongs {
    final byId = <String, SongModel>{};
    for (final song in [..._deviceSongs, ..._pickedSongs]) {
      byId[song.id] = song;
    }
    return byId.values.toList();
  }

  List<SongModel> get _visibleSongs {
    final query = _query.trim().toLowerCase();
    if (query.isEmpty) return _allSongs;
    return _allSongs.where((song) {
      return song.title.toLowerCase().contains(query) ||
          song.artist.toLowerCase().contains(query) ||
          (song.album?.toLowerCase().contains(query) ?? false);
    }).toList();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initializeApp();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _searchController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !_hasPermission) {
      _initializeApp();
    }
  }

  Future<void> _initializeApp() async {
    setState(() => _isLoading = true);
    _hasPermission = await _permissionService.requestMusicPermission();

    if (_hasPermission) {
      await _loadSongs();
    }

    _pickedSongs = await _storageService.getImportedSongs();

    if (!mounted) return;
    await context.read<AudioProvider>().restorePlaybackState(_allSongs);
    setState(() => _isLoading = false);
  }

  Future<void> _loadSongs() async {
    try {
      final songs = await _playlistService.getAllSongs();
      if (mounted) {
        setState(() => _deviceSongs = songs);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Lỗi khi tải bài hát: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _pickAudioFiles() async {
    final pickedSongs = await _playlistService.pickAudioFiles();
    if (pickedSongs.isEmpty || !mounted) return;
    setState(() => _pickedSongs = [..._pickedSongs, ...pickedSongs]);
    await _storageService.saveImportedSongs(_pickedSongs);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Đã thêm ${pickedSongs.length} file audio')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF191414),
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(child: _buildBody()),
            Consumer<AudioProvider>(
              builder: (context, provider, child) {
                if (provider.currentSong == null) {
                  return const SizedBox.shrink();
                }
                return const MiniPlayer();
              },
            ),
            NavigationBar(
              selectedIndex: _selectedTab,
              backgroundColor: const Color(0xFF121212),
              indicatorColor: const Color(0xFF1DB954),
              onDestinationSelected: (index) {
                setState(() => _selectedTab = index);
              },
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.library_music),
                  label: 'Bài hát',
                ),
                NavigationDestination(
                  icon: Icon(Icons.playlist_play),
                  label: 'Playlist',
                ),
              ],
            ),
          ],
        ),
      ),
      floatingActionButton: _selectedTab == 0
          ? FloatingActionButton(
              backgroundColor: const Color(0xFF1DB954),
              onPressed: () {
                _pickAudioFiles();
              },
              child: const Icon(Icons.file_open),
            )
          : FloatingActionButton(
              backgroundColor: const Color(0xFF1DB954),
              onPressed: _showCreatePlaylistDialog,
              child: const Icon(Icons.add),
            ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Nhạc của tôi',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
              IconButton(
                tooltip: 'Tải lại thư viện',
                icon: const Icon(Icons.refresh, color: Colors.white),
                onPressed: () {
                  _loadSongs();
                },
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _searchController,
            onChanged: (value) => setState(() => _query = value),
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search, color: Colors.grey),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Xóa tìm kiếm',
                      icon: const Icon(Icons.clear, color: Colors.grey),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _query = '');
                      },
                    ),
              hintText: 'Tìm bài hát, nghệ sĩ, album',
              hintStyle: const TextStyle(color: Colors.grey),
              filled: true,
              fillColor: const Color(0xFF282828),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF1DB954)),
      );
    }

    if (!_hasPermission && _allSongs.isEmpty) {
      return _buildPermissionDenied();
    }

    return _selectedTab == 0 ? _buildSongList() : _buildPlaylistList();
  }

  Widget _buildSongList() {
    final songs = _visibleSongs;
    if (songs.isEmpty) return _buildNoSongs();

    return RefreshIndicator(
      color: const Color(0xFF1DB954),
      onRefresh: _loadSongs,
      child: Consumer<AudioProvider>(
        builder: (context, provider, child) {
          return ListView.builder(
            itemCount: songs.length,
            itemBuilder: (context, index) {
              final song = songs[index];
              return SongTile(
                song: song,
                onTap: () => provider.setPlaylist(songs, index),
                onAddToPlaylist: () => _showAddToPlaylistSheet(song),
                onShowInfo: () => _showSongInfo(song),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildPlaylistList() {
    return Consumer<AudioProvider>(
      builder: (context, provider, child) {
        if (provider.userPlaylists.isEmpty) {
          return const Center(
            child: Text(
              'Chưa có playlist',
              style: TextStyle(color: Colors.grey, fontSize: 18),
            ),
          );
        }

        return ListView.builder(
          itemCount: provider.userPlaylists.length,
          itemBuilder: (context, index) {
            final playlist = provider.userPlaylists[index];
            final songs = provider.songsForPlaylist(playlist, _allSongs);
            return ListTile(
              leading: const Icon(Icons.queue_music, color: Color(0xFF1DB954)),
              title: Text(
                playlist.name,
                style: const TextStyle(color: Colors.white),
              ),
              subtitle: Text(
                '${songs.length} bài hát',
                style: const TextStyle(color: Colors.grey),
              ),
              trailing: IconButton(
                tooltip: 'Xóa playlist',
                icon: const Icon(Icons.delete_outline, color: Colors.grey),
                onPressed: () => provider.deletePlaylist(playlist.id),
              ),
              onTap: songs.isEmpty ? null : () => _openPlaylist(playlist),
            );
          },
        );
      },
    );
  }

  Widget _buildPermissionDenied() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.music_off, size: 80, color: Colors.grey),
            const SizedBox(height: 20),
            const Text(
              'Cần quyền truy cập nhạc',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
            const Text(
              'Hãy cấp quyền trong Cài đặt hoặc import file audio thủ công.',
              style: TextStyle(color: Colors.grey),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            OutlinedButton.icon(
              icon: const Icon(Icons.refresh, color: Color(0xFF1DB954)),
              label: const Text(
                'Thử lại',
                style: TextStyle(color: Color(0xFF1DB954)),
              ),
              onPressed: () {
                _initializeApp();
              },
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              icon: const Icon(Icons.settings),
              label: const Text('Mở Cài đặt'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1DB954),
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                openAppSettings();
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNoSongs() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.music_note, size: 80, color: Colors.grey),
          const SizedBox(height: 20),
          const Text(
            'Không tìm thấy nhạc',
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            icon: const Icon(Icons.file_open),
            label: const Text('Import file audio'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1DB954),
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              _pickAudioFiles();
            },
          ),
        ],
      ),
    );
  }

  void _showCreatePlaylistDialog() {
    final controller = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF282828),
          title: const Text(
            'Playlist mới',
            style: TextStyle(color: Colors.white),
          ),
          content: TextField(
            controller: controller,
            autofocus: true,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              hintText: 'Tên playlist',
              hintStyle: TextStyle(color: Colors.grey),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Hủy'),
            ),
            TextButton(
              onPressed: () {
                context.read<AudioProvider>().createPlaylist(controller.text);
                Navigator.pop(context);
              },
              child: const Text('Tạo'),
            ),
          ],
        );
      },
    );
  }

  void _showAddToPlaylistSheet(SongModel song) {
    if (context.read<AudioProvider>().userPlaylists.isEmpty) {
      _showCreatePlaylistDialog();
      return;
    }

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF282828),
      builder: (context) {
        return SafeArea(
          child: Consumer<AudioProvider>(
            builder: (context, provider, child) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ListTile(
                    leading: const Icon(Icons.add, color: Colors.white),
                    title: const Text(
                      'Tạo playlist mới',
                      style: TextStyle(color: Colors.white),
                    ),
                    onTap: () {
                      Navigator.pop(context);
                      _showCreatePlaylistDialog();
                    },
                  ),
                  ...provider.userPlaylists.map((playlist) {
                    return ListTile(
                      leading: const Icon(
                        Icons.playlist_add,
                        color: Colors.white,
                      ),
                      title: Text(
                        playlist.name,
                        style: const TextStyle(color: Colors.white),
                      ),
                      onTap: () {
                        provider.addSongToPlaylist(playlist.id, song);
                        Navigator.pop(context);
                      },
                    );
                  }),
                ],
              );
            },
          ),
        );
      },
    );
  }

  void _openPlaylist(PlaylistModel playlist) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF191414),
      builder: (context) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.75,
          minChildSize: 0.4,
          maxChildSize: 0.95,
          builder: (context, controller) {
            return Consumer<AudioProvider>(
              builder: (context, provider, child) {
                final currentPlaylist = provider.userPlaylists.firstWhere(
                  (item) => item.id == playlist.id,
                  orElse: () => playlist,
                );
                final currentSongs = provider.songsForPlaylist(
                  currentPlaylist,
                  _allSongs,
                );
                return ListView.builder(
                  controller: controller,
                  itemCount: currentSongs.length + 1,
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return ListTile(
                        title: Text(
                          currentPlaylist.name,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        subtitle: Text(
                          '${currentSongs.length} bài hát',
                          style: const TextStyle(color: Colors.grey),
                        ),
                        trailing: IconButton(
                          tooltip: 'Phát playlist',
                          icon: const Icon(
                            Icons.play_arrow,
                            color: Color(0xFF1DB954),
                          ),
                          onPressed: currentSongs.isEmpty
                              ? null
                              : () => provider.setPlaylist(currentSongs, 0),
                        ),
                      );
                    }

                    final song = currentSongs[index - 1];
                    return SongTile(
                      song: song,
                      onTap: () => provider.setPlaylist(currentSongs, index - 1),
                      onRemoveFromPlaylist: () => provider
                          .removeSongFromPlaylist(currentPlaylist.id, song.id),
                      onShowInfo: () => _showSongInfo(song),
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }

  void _showSongInfo(SongModel song) {
    showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF282828),
          title: Text(song.title, style: const TextStyle(color: Colors.white)),
          content: Text(
            'Nghệ sĩ: ${song.artist}\n'
            'Album: ${song.album ?? 'Không xác định'}\n'
            'Đường dẫn: ${song.filePath}',
            style: const TextStyle(color: Colors.grey),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Đóng'),
            ),
          ],
        );
      },
    );
  }
}
