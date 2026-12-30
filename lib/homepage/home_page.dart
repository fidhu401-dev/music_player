
import 'package:flutter/material.dart';
import 'package:music/favorites/favorite_page.dart';
import 'package:music/palyer_page.dart/full_player_page.dart';
import 'package:music/palyer_page.dart/player_service.dart';
import 'package:music/playlist/playlist_page.dart';
import 'package:on_audio_query/on_audio_query.dart';

import '../songs/songs_page.dart';
import '../services/music_service.dart';
import '../services/recently_played_service.dart';
import '../settings/settings_page.dart';

const Color backgroundColor = Color(0xFF080811);
const Color cardColor = Color(0xFF171725);
const Color purpleColor = Color(0xFF941BFF);

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int selectedIndex = 0;
  int _songsPageKey = 0;
  int _playlistPageKey = 0;
  int _songCount = 0;

  List<SongModel> _recentSongs = [];

  final AudioPlayerService _audioService = AudioPlayerService();
  final MusicService _musicService = MusicService();
  final RecentlyPlayedService _recentService =
      RecentlyPlayedService();

  @override
  void initState() {
    super.initState();

    _audioService.currentSong.addListener(_updatePlayer);

    _audioService.player.playerStateStream.listen((state) {
      if (mounted) setState(() {});
    });

    _loadHomeData();
  }

  Future<void> _loadHomeData() async {
    try {
      final permissionGranted =
          await _musicService.requestPermission();

      if (!permissionGranted) return;

      final allSongs = await _musicService.getSongs();
      final recentIds = await _recentService.getRecentlyPlayed();

      final uniqueRecentIds = recentIds.toSet().toList();

      final recentSongs = uniqueRecentIds
          .map((id) {
            try {
              return allSongs.firstWhere(
                (song) => song.id == id,
              );
            } catch (_) {
              return null;
            }
          })
          .whereType<SongModel>()
          .toList();

      final currentSong = _audioService.currentSong.value;

      if (currentSong != null) {
        recentSongs.removeWhere(
          (song) => song.id == currentSong.id,
        );
        recentSongs.insert(0, currentSong);
      }

      if (!mounted) return;

      setState(() {
        _songCount = allSongs.length;
        _recentSongs = recentSongs;
      });
    } catch (e) {
      debugPrint('Error loading home data: $e');
    }
  }

  void _updatePlayer() {
    if (!mounted) return;

    final currentSong = _audioService.currentSong.value;

    if (currentSong != null) {
      setState(() {
        _recentSongs.removeWhere(
          (song) => song.id == currentSong.id,
        );
        _recentSongs.insert(0, currentSong);
      });
    } else {
      setState(() {});
    }
  }

  Future<void> _playRecentSong(SongModel song) async {
    try {
      await _audioService.playSong(song);
    } catch (e) {
      debugPrint('Error playing recent song: $e');
    }
  }

  Future<void> _openFullPlayer() async {
    if (_audioService.currentSong.value == null) return;

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const FullPlayerPage(),
      ),
    );

    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _openFavorites() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const FavoritesPage(),
      ),
    );

    if (!mounted) return;

    setState(() {
      _songsPageKey++;
    });
  }

  void _selectTab(int index) {
    setState(() {
      selectedIndex = index;

      if (index == 1) {
        _songsPageKey++;
      }

      if (index == 2) {
        _playlistPageKey++;
      }
    });
  }

  void _openAllSongs() {
    _selectTab(1);
  }

  void _openSearch() {
    debugPrint('SEARCH BUTTON CLICKED');
    _selectTab(1);
  }

  void _openPlaylists() {
    _selectTab(2);
  }

  Future<void> _openSettings() async {
    debugPrint('SETTINGS BUTTON CLICKED');

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SettingsPage(
          onRecentlyPlayedCleared: () {
            if (!mounted) return;

            setState(() {
              _recentSongs.clear();
            });
          },
        ),
      ),
    );
  }

  @override
  void dispose() {
    _audioService.currentSong.removeListener(_updatePlayer);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final currentSong = _audioService.currentSong.value;

    final pageBackground =
        isDark ? backgroundColor : const Color(0xFFF5F5FA);

    final miniPlayerBackground =
        isDark ? const Color(0xFF202033) : Colors.white;

    final primaryText =
        isDark ? Colors.white : const Color(0xFF171725);

    final secondaryText =
        isDark ? Colors.white54 : Colors.black54;

    return Scaffold(
      backgroundColor: pageBackground,
      body: SafeArea(
        child: IndexedStack(
          index: selectedIndex,
          children: [
            HomeContent(
              onFavoritesTap: _openFavorites,
              onAllSongsTap: _openAllSongs,
              onPlaylistsTap: _openPlaylists,
              onSearchTap: _openSearch,
              onSettingsTap: _openSettings,
              songCount: _songCount,
              recentSongs: _recentSongs,
              onRecentSongTap: _playRecentSong,
            ),
            SongsPage(
              key: ValueKey(_songsPageKey),
            ),
            PlaylistPage(
              key: ValueKey(_playlistPageKey),
            ),
            Center(
              child: Text(
                'Profile',
                style: TextStyle(
                  color: primaryText,
                  fontSize: 22,
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (currentSong != null) ...[
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 12),
              child: Material(
                color: miniPlayerBackground,
                borderRadius: BorderRadius.circular(18),
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: _openFullPlayer,
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: QueryArtworkWidget(
                            key: ValueKey(currentSong.id),
                            id: currentSong.id,
                            type: ArtworkType.AUDIO,
                            artworkWidth: 48,
                            artworkHeight: 48,
                            artworkFit: BoxFit.cover,
                            artworkBorder: BorderRadius.zero,
                            nullArtworkWidget: _defaultArtwork(),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              Text(
                                currentSong.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: primaryText,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                currentSong.artist ?? 'Unknown Artist',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: secondaryText,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () async {
                            await _audioService.togglePlayback();
                          },
                          icon: Icon(
                            _audioService.player.playing
                                ? Icons.pause
                                : Icons.play_arrow,
                            color: primaryText,
                          ),
                        ),
                        IconButton(
                          onPressed: () => _selectTab(1),
                          icon: Icon(
                            Icons.queue_music,
                            color: primaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
          NavigationBar(
            backgroundColor:
                isDark ? const Color(0xFF10101D) : Colors.white,
            indicatorColor: purpleColor.withOpacity(0.2),
            selectedIndex: selectedIndex,
            onDestinationSelected: _selectTab,
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home),
                label: 'Home',
              ),
              NavigationDestination(
                icon: Icon(Icons.music_note_outlined),
                selectedIcon: Icon(Icons.music_note),
                label: 'Songs',
              ),
              NavigationDestination(
                icon: Icon(Icons.queue_music_outlined),
                selectedIcon: Icon(Icons.queue_music),
                label: 'Playlists',
              ),
              NavigationDestination(
                icon: Icon(Icons.person_outline),
                selectedIcon: Icon(Icons.person),
                label: 'Profile',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _defaultArtwork() {
    return Container(
      height: 48,
      width: 48,
      color: purpleColor.withOpacity(0.2),
      child: const Icon(
        Icons.music_note,
        color: Colors.white,
        size: 28,
      ),
    );
  }
}

class HomeContent extends StatelessWidget {
  final VoidCallback onFavoritesTap;
  final VoidCallback onAllSongsTap;
  final VoidCallback onPlaylistsTap;
  final VoidCallback onSearchTap;
  final VoidCallback onSettingsTap;
  final int songCount;
  final List<SongModel> recentSongs;
  final Function(SongModel) onRecentSongTap;

  const HomeContent({
    super.key,
    required this.onFavoritesTap,
    required this.onAllSongsTap,
    required this.onPlaylistsTap,
    required this.onSearchTap,
    required this.onSettingsTap,
    required this.songCount,
    required this.recentSongs,
    required this.onRecentSongTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final primaryText =
        isDark ? Colors.white : const Color(0xFF171725);

    final secondaryText =
        isDark ? Colors.white60 : Colors.black54;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'My Music',
                style: TextStyle(
                  fontSize: 29,
                  fontWeight: FontWeight.bold,
                  color: primaryText,
                ),
              ),
              Row(
                children: [
                  IconButton(
                    onPressed: () {
                      debugPrint('SEARCH ICON TAPPED');
                      onSearchTap();
                    },
                    icon: const Icon(Icons.search, size: 28),
                  ),
                  IconButton(
                    onPressed: () {
                      debugPrint('SETTINGS ICON TAPPED');
                      onSettingsTap();
                    },
                    icon: const Icon(
                      Icons.settings_outlined,
                      size: 26,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 25),
          Container(
            width: double.infinity,
            height: 185,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(25),
              gradient: const LinearGradient(
                colors: [
                  Color(0xFF4B08A8),
                  Color(0xFF941BFF),
                  Color(0xFF32105E),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: [
                BoxShadow(
                  color: purpleColor.withOpacity(0.25),
                  blurRadius: 25,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Good Music\nGood Mood',
                        style: TextStyle(
                          fontSize: 23,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Play your favorite songs',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.white70,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        height: 38,
                        width: 38,
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.play_arrow,
                          color: purpleColor,
                          size: 28,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.album,
                  color: Colors.white,
                  size: 90,
                ),
              ],
            ),
          ),
          const SizedBox(height: 30),
          Text(
            'Quick Access',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: primaryText,
            ),
          ),
          const SizedBox(height: 15),
          Row(
            children: [
              Expanded(
                child: _quickCard(
                  'All Songs',
                  '$songCount Songs',
                  Icons.music_note,
                  const Color(0xFF491B50),
                  const Color(0xFFFF35C5),
                  onTap: onAllSongsTap,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _quickCard(
                  'Recently Played',
                  '${recentSongs.length} Songs',
                  Icons.access_time,
                  const Color(0xFF123D31),
                  const Color(0xFF32DB91),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _quickCard(
                  'Favorites',
                  'Your favorite songs',
                  Icons.favorite,
                  const Color(0xFF49301D),
                  Colors.orange,
                  onTap: onFavoritesTap,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _quickCard(
                  'Playlists',
                  'Your playlists',
                  Icons.queue_music,
                  const Color(0xFF172F52),
                  Colors.blueAccent,
                  onTap: onPlaylistsTap,
                ),
              ),
            ],
          ),
          const SizedBox(height: 30),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Recently Played',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: primaryText,
                ),
              ),
              TextButton(
                onPressed: () {},
                child: const Text(
                  'See All →',
                  style: TextStyle(color: purpleColor),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (recentSongs.isEmpty)
            SizedBox(
              height: 120,
              child: Center(
                child: Text(
                  'No recently played songs yet',
                  style: TextStyle(color: secondaryText),
                ),
              ),
            )
          else
            SizedBox(
              height: 145,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: recentSongs.length,
                itemBuilder: (context, index) {
                  final song = recentSongs[index];

                  return GestureDetector(
                    onTap: () => onRecentSongTap(song),
                    child: SizedBox(
                      width: 115,
                      child: Padding(
                        padding: const EdgeInsets.only(right: 13),
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(16),
                              child: QueryArtworkWidget(
                                id: song.id,
                                type: ArtworkType.AUDIO,
                                artworkWidth: 115,
                                artworkHeight: 105,
                                artworkFit: BoxFit.cover,
                                nullArtworkWidget: Container(
                                  height: 105,
                                  width: 115,
                                  decoration: BoxDecoration(
                                    borderRadius:
                                        BorderRadius.circular(16),
                                    gradient: LinearGradient(
                                      colors: [
                                        purpleColor.withOpacity(0.8),
                                        cardColor,
                                      ],
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.music_note,
                                    size: 40,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 7),
                            Text(
                              song.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                                color: primaryText,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          const SizedBox(height: 15),
        ],
      ),
    );
  }

  Widget _quickCard(
    String title,
    String subtitle,
    IconData icon,
    Color background,
    Color iconColor, {
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        height: 85,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: iconColor,
              size: 30,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: Colors.white60,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
