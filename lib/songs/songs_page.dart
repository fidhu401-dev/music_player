import 'dart:async';
import 'package:flutter/material.dart';
import 'package:music/favorites/favorite_service.dart';
import 'package:on_audio_query/on_audio_query.dart';

import '../services/music_service.dart';
import '../services/theme_service.dart';
import '../palyer_page.dart/player_service.dart';
import '../playlist/playlist_service.dart';

class SongsPage extends StatefulWidget {
  const SongsPage({super.key});

  @override
  State<SongsPage> createState() => _SongsPageState();
}

class _SongsPageState extends State<SongsPage> {
  final MusicService _musicService = MusicService();
  final AudioPlayerService _audioService = AudioPlayerService();
  final FavoritesService _favoritesService = FavoritesService();
  final PlaylistService _playlistService = PlaylistService();

  final TextEditingController _searchController =
      TextEditingController();

  final ScrollController _scrollController = ScrollController();

  StreamSubscription? _playerSubscription;

  List<SongModel> _songs = [];
  Set<int> _favoriteIds = {};
  Set<int> _playlistSongIds = {};

  // Metadata read directly from audio files.
  final Map<int, String> _artistMetadata = {};
  final Map<int, String> _albumMetadata = {};

  bool _isLoading = true;
  bool _hasPermission = false;
  String _searchText = '';

  static const Color purpleColor = Color(0xFF941BFF);

  bool get _isDark => ThemeService.isDark.value;

  Color get _backgroundColor =>
      _isDark ? const Color(0xFF080811) : const Color(0xFFF5F5FA);

  Color get _cardColor =>
      _isDark ? const Color(0xFF171725) : Colors.white;

  Color get _primaryTextColor =>
      _isDark ? Colors.white : const Color(0xFF171725);

  Color get _secondaryTextColor =>
      _isDark ? Colors.white54 : Colors.black54;

  @override
  void initState() {
    super.initState();

    _loadSongs();

    _playerSubscription =
        _audioService.player.playerStateStream.listen((state) {
      if (mounted) {
        setState(() {});
      }
    });
  }

  Future<void> _loadSongs() async {
    try {
      final permission = await _musicService.requestPermission();

      if (!mounted) return;

      if (!permission) {
        setState(() {
          _hasPermission = false;
          _isLoading = false;
        });
        return;
      }

      final results = await Future.wait([
        _musicService.getSongs(),
        _favoritesService.getFavorites(),
      ]);

      if (!mounted) return;

      final loadedSongs = results[0] as List<SongModel>;

      setState(() {
        _songs = loadedSongs;
        _favoriteIds = results[1] as Set<int>;
        _hasPermission = true;
        _isLoading = false;
      });

      // Read missing artist and album metadata from audio files.
      await _loadFileMetadata(loadedSongs);

      await _loadPlaylistSongIds();
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      debugPrint('Error loading songs: $e');
    }
  }

  Future<void> _loadFileMetadata(List<SongModel> songs) async {
    for (final song in songs) {
      final artistMissing =
          _getMetadata(song.artist, '').isEmpty;

      final albumMissing =
          _getMetadata(song.album, '').isEmpty;

      if (!artistMissing && !albumMissing) {
        continue;
      }

      try {
        final metadata =
            await _musicService.getFileMetadata(song.data);

        if (metadata == null) continue;

        final artist = _getMetadata(metadata.artist, '');
        final album = _getMetadata(metadata.album, '');

        if (artist.isNotEmpty) {
          _artistMetadata[song.id] = artist;
        }

        if (album.isNotEmpty) {
          _albumMetadata[song.id] = album;
        }

        if (mounted) {
          setState(() {});
        }
      } catch (e) {
        debugPrint(
          'Metadata error for ${song.title}: $e',
        );
      }
    }
  }

  Future<void> _loadPlaylistSongIds() async {
    try {
      final playlists = await _playlistService.getPlaylists();

      final songIds = <int>{};

      for (final playlist in playlists) {
        final ids =
            await _playlistService.getPlaylistSongIds(playlist);

        songIds.addAll(ids);
      }

      if (!mounted) return;

      setState(() {
        _playlistSongIds = songIds;
      });
    } catch (e) {
      debugPrint('Error loading playlist song IDs: $e');
    }
  }

  Future<void> _toggleFavorite(SongModel song) async {
    await _favoritesService.toggleFavorite(song.id);

    final updatedFavorites =
        await _favoritesService.getFavorites();

    if (!mounted) return;

    setState(() {
      _favoriteIds = updatedFavorites;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _favoriteIds.contains(song.id)
              ? 'Added to Favorites ❤️'
              : 'Removed from Favorites',
        ),
        duration: const Duration(seconds: 1),
      ),
    );
  }

  Future<void> _showPlaylistDialog(SongModel song) async {
    try {
      final playlists = await _playlistService.getPlaylists();

      if (!mounted) return;

      if (playlists.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Create a playlist first!'),
          ),
        );
        return;
      }

      final selectedPlaylists = <String>{};
      final loadingPlaylists = <String>{};

      for (final playlist in playlists) {
        final songIds =
            await _playlistService.getPlaylistSongIds(playlist);

        if (songIds.contains(song.id)) {
          selectedPlaylists.add(playlist);
        }
      }

      if (!mounted) return;

      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          return StatefulBuilder(
            builder: (context, setDialogState) {
              return AlertDialog(
                backgroundColor: _cardColor,
                title: Text(
                  'Add to Playlist',
                  style: TextStyle(
                    color: _primaryTextColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                content: SizedBox(
                  width: double.maxFinite,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        song.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: _secondaryTextColor,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 15),
                      Flexible(
                        child: ListView.builder(
                          shrinkWrap: true,
                          itemCount: playlists.length,
                          itemBuilder: (context, index) {
                            final playlist = playlists[index];

                            final isSelected =
                                selectedPlaylists.contains(playlist);

                            final isBusy =
                                loadingPlaylists.contains(playlist);

                            return CheckboxListTile(
                              contentPadding: EdgeInsets.zero,
                              activeColor: purpleColor,
                              checkColor: Colors.white,
                              controlAffinity:
                                  ListTileControlAffinity.leading,
                              value: isSelected,
                              onChanged: isBusy
                                  ? null
                                  : (value) async {
                                      setDialogState(() {
                                        loadingPlaylists.add(playlist);
                                      });

                                      try {
                                        if (value == true) {
                                          await _playlistService
                                              .addSongToPlaylist(
                                            playlist,
                                            song.id,
                                          );

                                          selectedPlaylists.add(playlist);
                                        } else {
                                          await _playlistService
                                              .removeSongFromPlaylist(
                                            playlist,
                                            song.id,
                                          );

                                          selectedPlaylists.remove(playlist);
                                        }

                                        if (mounted) {
                                          setState(() {
                                            if (selectedPlaylists.isNotEmpty) {
                                              _playlistSongIds.add(song.id);
                                            } else {
                                              _playlistSongIds.remove(song.id);
                                            }
                                          });
                                        }
                                      } catch (e) {
                                        debugPrint(
                                          'Playlist update error: $e',
                                        );
                                      } finally {
                                        loadingPlaylists.remove(playlist);
                                        setDialogState(() {});
                                      }
                                    },
                              title: Text(
                                playlist,
                                style: TextStyle(
                                  color: _primaryTextColor,
                                  fontSize: 14,
                                ),
                              ),
                              secondary: const Icon(
                                Icons.queue_music,
                                color: purpleColor,
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () {
                      Navigator.pop(dialogContext);
                    },
                    child: const Text(
                      'Done',
                      style: TextStyle(color: purpleColor),
                    ),
                  ),
                ],
              );
            },
          );
        },
      );

      await _loadPlaylistSongIds();
    } catch (e) {
      debugPrint('Error opening playlist dialog: $e');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to load playlists'),
        ),
      );
    }
  }

  String _getMetadata(String? value, String fallback) {
    final text = value?.trim() ?? '';

    if (text.isEmpty || text.toLowerCase() == '<unknown>') {
      return fallback;
    }

    return text;
  }

  String _getArtist(SongModel song) {
    final original = _getMetadata(song.artist, '');

    if (original.isNotEmpty) return original;

    return _artistMetadata[song.id] ?? 'Unknown Artist';
  }

  String _getAlbum(SongModel song) {
    final original = _getMetadata(song.album, '');

    if (original.isNotEmpty) return original;

    return _albumMetadata[song.id] ?? 'Unknown Album';
  }

  void _showSongDetails(SongModel song) {
    final artist = _getArtist(song);
    final album = _getAlbum(song);

    final filePath = song.data;
    final fileName = filePath.split('/').last;

    final extensionIndex = fileName.lastIndexOf('.');
    final fileFormat = extensionIndex != -1
        ? fileName.substring(extensionIndex + 1).toUpperCase()
        : 'Unknown';

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: _cardColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: Row(
            children: [
              const Icon(
                Icons.info_outline,
                color: purpleColor,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Song Details',
                  style: TextStyle(
                    color: _primaryTextColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _detailRow('Title', song.title),
                _detailRow('Artist', artist),
                _detailRow('Album', album),
                _detailRow(
                  'Duration',
                  _formatDuration(song.duration),
                ),
                _detailRow('File Format', fileFormat),
                const SizedBox(height: 8),
                Text(
                  'File Location',
                  style: TextStyle(
                    color: purpleColor,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 5),
                SelectableText(
                  filePath,
                  style: TextStyle(
                    color: _secondaryTextColor,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text(
                'Close',
                style: TextStyle(color: purpleColor),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: purpleColor,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              color: _primaryTextColor,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _playSong(SongModel song) async {
    if (song.data.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Song file not available'),
        ),
      );
      return;
    }

    try {
      await _audioService.playSong(
        song,
        queue: _songs,
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to play song: $e'),
        ),
      );
    }
  }

  Future<void> _shuffleSongs() async {
    if (_songs.isEmpty) return;

    try {
      await _audioService.playShuffledSongs(_songs);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to shuffle songs: $e'),
        ),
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
  }

  List<SongModel> get _filteredSongs {
    if (_searchText.isEmpty) return _songs;

    return _songs.where((song) {
      final title = song.title.toLowerCase();
      final artist = _getArtist(song).toLowerCase();
      final album = _getAlbum(song).toLowerCase();

      return title.contains(_searchText) ||
          artist.contains(_searchText) ||
          album.contains(_searchText);
    }).toList();
  }

  String _formatDuration(int? milliseconds) {
    if (milliseconds == null || milliseconds <= 0) {
      return '0:00';
    }

    final duration = Duration(milliseconds: milliseconds);

    return '${duration.inMinutes}:${(duration.inSeconds % 60).toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    _playerSubscription?.cancel();
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filteredSongs = _filteredSongs;

    return Scaffold(
      backgroundColor: _backgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
              child: TextField(
                controller: _searchController,
                onChanged: (value) {
                  setState(() {
                    _searchText = value.toLowerCase().trim();
                  });
                },
                style: TextStyle(color: _primaryTextColor),
                decoration: InputDecoration(
                  hintText: 'Search songs, artists or albums...',
                  hintStyle: TextStyle(
                    color: _secondaryTextColor,
                  ),
                  prefixIcon: const Icon(
                    Icons.search,
                    color: purpleColor,
                  ),
                  filled: true,
                  fillColor: _cardColor,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(15),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            Expanded(
              child: _buildSongList(filteredSongs),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSongList(List<SongModel> songs) {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          color: purpleColor,
        ),
      );
    }

    if (!_hasPermission || _songs.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.music_off,
              color: purpleColor,
              size: 60,
            ),
            const SizedBox(height: 15),
            Text(
              _hasPermission
                  ? 'No songs found'
                  : 'Music permission required',
              style: TextStyle(
                color: _primaryTextColor,
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 15),
            ElevatedButton(
              onPressed: () {
                setState(() => _isLoading = true);
                _loadSongs();
              },
              child: const Text('Refresh'),
            ),
          ],
        ),
      );
    }

    if (songs.isEmpty) {
      return Center(
        child: Text(
          'No matching songs',
          style: TextStyle(color: _secondaryTextColor),
        ),
      );
    }

    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      itemCount: songs.length + 3,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              'My Songs',
              style: TextStyle(
                color: _primaryTextColor,
                fontSize: 27,
                fontWeight: FontWeight.bold,
              ),
            ),
          );
        }

        if (index == 1) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 22),
            child: Text(
              '${_songs.length} songs on your device',
              style: TextStyle(
                color: _secondaryTextColor,
                fontSize: 14,
              ),
            ),
          );
        }

        if (index == 2) {
          return const SizedBox.shrink();
        }

        final song = songs[index - 3];

        return _buildSongTile(song);
      },
    );
  }

  Widget _buildSongTile(SongModel song) {
    final currentSong = _audioService.currentSong.value;
    final isCurrent = currentSong?.id == song.id;
    final isFavorite = _favoriteIds.contains(song.id);
    final isInPlaylist = _playlistSongIds.contains(song.id);

    final artist = _getArtist(song);
    final album = _getAlbum(song);

    return Padding(
      key: ValueKey(song.id),
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(15),
        child: InkWell(
          borderRadius: BorderRadius.circular(15),
          onTap: () => _togglePlayback(song),
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: _cardColor,
              borderRadius: BorderRadius.circular(15),
              border: isCurrent
                  ? Border.all(
                      color: purpleColor,
                      width: 1.2,
                    )
                  : null,
            ),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: QueryArtworkWidget(
                    key: ValueKey('artwork_${song.id}'),
                    id: song.id,
                    type: ArtworkType.AUDIO,
                    artworkFit: BoxFit.cover,
                    artworkWidth: 55,
                    artworkHeight: 55,
                    nullArtworkWidget: Container(
                      width: 55,
                      height: 55,
                      color: purpleColor.withValues(alpha: 0.18),
                      child: const Icon(
                        Icons.music_note,
                        color: purpleColor,
                        size: 28,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        song.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: isCurrent
                              ? purpleColor
                              : _primaryTextColor,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        artist,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: _secondaryTextColor,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        album,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: _secondaryTextColor.withValues(alpha: 0.75),
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: isInPlaylist
                      ? 'Added to Playlist'
                      : 'Add to Playlist',
                  onPressed: () => _showPlaylistDialog(song),
                  icon: const Icon(
                    Icons.add_circle_outline,
                    color: purpleColor,
                  ),
                ),
                IconButton(
                  tooltip: 'Add or remove favorite',
                  onPressed: () => _toggleFavorite(song),
                  icon: Icon(
                    isFavorite
                        ? Icons.favorite
                        : Icons.favorite_border,
                    color: isFavorite
                        ? Colors.redAccent
                        : _secondaryTextColor,
                  ),
                ),
                PopupMenuButton<String>(
                  tooltip: 'More options',
                  color: _cardColor,
                  icon: Icon(
                    Icons.more_vert,
                    color: _secondaryTextColor,
                  ),
                  onSelected: (value) {
                    if (value == 'details') {
                      _showSongDetails(song);
                    }
                  },
                  itemBuilder: (context) => [
                    PopupMenuItem<String>(
                      value: 'details',
                      child: Row(
                        children: [
                          const Icon(
                            Icons.info_outline,
                            color: purpleColor,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            'Song Details',
                            style: TextStyle(
                              color: _primaryTextColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                Text(
                  _formatDuration(song.duration),
                  style: TextStyle(
                    color: _secondaryTextColor,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
