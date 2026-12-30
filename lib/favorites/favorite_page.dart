
import 'package:flutter/material.dart';
import 'package:music/favorites/favorite_service.dart';
import 'package:on_audio_query/on_audio_query.dart';

import '../services/music_service.dart';
import '../palyer_page.dart/player_service.dart';

class FavoritesPage extends StatefulWidget {
  const FavoritesPage({super.key});

  @override
  State<FavoritesPage> createState() => _FavoritesPageState();
}

class _FavoritesPageState extends State<FavoritesPage> {
  final FavoritesService _favoritesService = FavoritesService();
  final MusicService _musicService = MusicService();
  final AudioPlayerService _audioService = AudioPlayerService();

  List<SongModel> _favoriteSongs = [];
  bool _isLoading = true;

  static const Color purpleColor = Color(0xFF941BFF);
  static const Color cardColor = Color(0xFF171725);

  @override
  void initState() {
    super.initState();
    _loadFavorites();

    _audioService.player.playerStateStream.listen((state) {
      if (mounted) setState(() {});
    });
  }

  Future<void> _loadFavorites() async {
    try {
      final permission = await _musicService.requestPermission();

      if (!permission) {
        if (mounted) setState(() => _isLoading = false);
        return;
      }

      final results = await Future.wait([
        _musicService.getSongs(),
        _favoritesService.getFavorites(),
      ]);

      final songs = results[0] as List<SongModel>;
      final favoriteIds = results[1] as Set<int>;

      if (!mounted) return;

      setState(() {
        _favoriteSongs = songs
            .where((song) => favoriteIds.contains(song.id))
            .toList();
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error loading favorites: $e');

      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _toggleFavorite(SongModel song) async {
    await _favoritesService.removeFavorite(song.id);

    if (!mounted) return;

    setState(() {
      _favoriteSongs.removeWhere((item) => item.id == song.id);
    });
  }

  Future<void> _playSong(SongModel song) async {
    try {
      await _audioService.playSong(song);

      if (mounted) setState(() {});
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to play song: $e')),
      );
    }
  }

  Future<void> _togglePlayback(SongModel song) async {
    final currentSong = _audioService.currentSong.value;

    if (currentSong?.id == song.id) {
      await _audioService.togglePlayback();
    } else {
      await _playSong(song);
    }

    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF080811),
      appBar: AppBar(
        backgroundColor: const Color(0xFF080811),
        foregroundColor: Colors.white,
        title: const Text(
          'My Favorites ❤️',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: _buildContent(),
    );
  }

  Widget _buildContent() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: purpleColor),
      );
    }

    if (_favoriteSongs.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.favorite_border,
              color: purpleColor,
              size: 70,
            ),
            SizedBox(height: 15),
            Text(
              'No Favorite Songs Yet',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Add songs using the heart button.',
              style: TextStyle(color: Colors.white54),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _favoriteSongs.length,
      itemBuilder: (context, index) {
        final song = _favoriteSongs[index];

        final isCurrent =
            _audioService.currentSong.value?.id == song.id;
        final isPlaying =
            isCurrent && _audioService.player.playing;

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(15),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: QueryArtworkWidget(
                  id: song.id,
                  type: ArtworkType.AUDIO,
                  artworkWidth: 55,
                  artworkHeight: 55,
                  artworkFit: BoxFit.cover,
                  nullArtworkWidget: Container(
                    width: 55,
                    height: 55,
                    color: purpleColor.withValues(alpha: 0.18),
                    child: const Icon(
                      Icons.music_note,
                      color: purpleColor,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GestureDetector(
                  onTap: () => _togglePlayback(song),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        song.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: isCurrent ? purpleColor : Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        song.artist ?? 'Unknown Artist',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white54,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              IconButton(
                onPressed: () => _toggleFavorite(song),
                icon: const Icon(
                  Icons.favorite,
                  color: Colors.redAccent,
                ),
              ),
              IconButton(
                onPressed: () => _togglePlayback(song),
                icon: Icon(
                  isPlaying ? Icons.pause : Icons.play_arrow,
                  color: purpleColor,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
