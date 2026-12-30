
import 'package:flutter/material.dart';
import 'package:on_audio_query/on_audio_query.dart';

import 'package:music/favorites/favorite_service.dart';
import 'package:music/playlist/playlist_service.dart';

import 'player_service.dart';

class FullPlayerPage extends StatefulWidget {
  const FullPlayerPage({super.key});

  @override
  State<FullPlayerPage> createState() => _FullPlayerPageState();
}

class _FullPlayerPageState extends State<FullPlayerPage> {
  final AudioPlayerService _audioService = AudioPlayerService();
  final FavoritesService _favoritesService = FavoritesService();
  final PlaylistService _playlistService = PlaylistService();

  static const Color purpleColor = Color(0xFF941BFF);

  bool _isFavorite = false;
  int? _favoriteSongId;

  @override
  void initState() {
    super.initState();

    _audioService.currentSong.addListener(_handleSongChanged);

    final song = _audioService.currentSong.value;

    if (song != null) {
      _loadFavoriteStatus(song.id);
    }
  }

  @override
  void dispose() {
    _audioService.currentSong.removeListener(_handleSongChanged);
    super.dispose();
  }

  void _handleSongChanged() {
    final song = _audioService.currentSong.value;

    if (song != null && song.id != _favoriteSongId) {
      _loadFavoriteStatus(song.id);
    }
  }

  Future<void> _loadFavoriteStatus(int songId) async {
    _favoriteSongId = songId;

    final favorites = await _favoritesService.getFavorites();

    if (!mounted || _favoriteSongId != songId) return;

    setState(() {
      _isFavorite = favorites.contains(songId);
    });
  }

  Future<void> _toggleFavorite(SongModel song) async {
    await _favoritesService.toggleFavorite(song.id);

    final favorites = await _favoritesService.getFavorites();

    if (!mounted) return;

    setState(() {
      _isFavorite = favorites.contains(song.id);
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _isFavorite ? 'Added to Favorites' : 'Removed from Favorites',
        ),
        duration: const Duration(seconds: 1),
        backgroundColor: cardColor(context),
      ),
    );
  }

  Future<void> _showAddToPlaylistDialog(SongModel song) async {
    final playlists = await _playlistService.getPlaylists();

    if (!mounted) return;

    if (playlists.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Create a playlist first'),
          backgroundColor: cardColor(context),
        ),
      );
      return;
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : Colors.black87;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: cardColor(context),
          title: Text(
            'Add to Playlist',
            style: TextStyle(color: textColor),
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: playlists.length,
              itemBuilder: (context, index) {
                final playlist = playlists[index];

                return ListTile(
                  leading: const Icon(
                    Icons.queue_music,
                    color: purpleColor,
                  ),
                  title: Text(
                    playlist,
                    style: TextStyle(color: textColor),
                  ),
                  onTap: () async {
                    final added = await _playlistService.addSongToPlaylist(
                      playlist,
                      song.id,
                    );

                    if (!dialogContext.mounted) return;

                    Navigator.pop(dialogContext);

                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          added
                              ? 'Added to $playlist'
                              : 'Song already exists in $playlist',
                        ),
                        backgroundColor: cardColor(context),
                        duration: const Duration(seconds: 1),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text(
                'Cancel',
                style: TextStyle(color: purpleColor),
              ),
            ),
          ],
        );
      },
    );
  }

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes;
    final seconds = (duration.inSeconds % 60).toString().padLeft(2, '0');

    return '$minutes:$seconds';
  }

  Future<void> _seekBy(Duration offset) async {
    final player = _audioService.player;
    final duration = player.duration ?? Duration.zero;

    Duration newPosition = player.position + offset;

    if (newPosition < Duration.zero) {
      newPosition = Duration.zero;
    }

    if (newPosition > duration) {
      newPosition = duration;
    }

    await player.seek(newPosition);
  }

  void _goBack() {
    FocusManager.instance.primaryFocus?.unfocus();
    Navigator.pop(context);
  }

  Color backgroundColor(BuildContext context) {
    return Theme.of(context).scaffoldBackgroundColor;
  }

  Color cardColor(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? const Color(0xFF171725) : const Color(0xFFE8E8F0);
  }

  Color primaryTextColor(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? Colors.white : Colors.black87;
  }

  Color secondaryTextColor(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? Colors.white54 : Colors.black54;
  }

  Color iconColor(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? Colors.white70 : Colors.black54;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final primaryText = primaryTextColor(context);
    final secondaryText = secondaryTextColor(context);
    final playerBackground = backgroundColor(context);
    final playerCard = cardColor(context);
    final playerIcon = iconColor(context);

    return Scaffold(
      backgroundColor: playerBackground,
      body: SafeArea(
        child: ValueListenableBuilder<SongModel?>(
          valueListenable: _audioService.currentSong,
          builder: (context, song, child) {
            if (song == null) {
              return Center(
                child: Text(
                  'No song playing',
                  style: TextStyle(color: primaryText),
                ),
              );
            }

            return Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 25,
                vertical: 12,
              ),
              child: Column(
                children: [
                  // Top header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        onPressed: _goBack,
                        icon: Icon(
                          Icons.keyboard_arrow_down,
                          color: primaryText,
                          size: 35,
                        ),
                      ),
                      Text(
                        'NOW PLAYING',
                        style: TextStyle(
                          color: secondaryText,
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 2,
                        ),
                      ),
                      const SizedBox(width: 48),
                    ],
                  ),

                  const Spacer(),

                  // Song artwork
                  Container(
                    width: double.infinity,
                    constraints: const BoxConstraints(
                      maxWidth: 340,
                      maxHeight: 340,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(25),
                      boxShadow: [
                        BoxShadow(
                          color: purpleColor.withOpacity(0.3),
                          blurRadius: 35,
                          spreadRadius: 3,
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(25),
                      child: QueryArtworkWidget(
                        id: song.id,
                        type: ArtworkType.AUDIO,
                        artworkFit: BoxFit.cover,
                        artworkWidth: 340,
                        artworkHeight: 340,
                        nullArtworkWidget: Container(
                          color: playerCard,
                          child: const Icon(
                            Icons.music_note,
                            color: purpleColor,
                            size: 110,
                          ),
                        ),
                      ),
                    ),
                  ),

                  const Spacer(),

                  // Song details and action buttons
                  SizedBox(
                    width: double.infinity,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          song.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: primaryText,
                            fontSize: 23,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          song.artist ?? 'Unknown Artist',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: secondaryText,
                            fontSize: 16,
                          ),
                        ),

                        const SizedBox(height: 12),

                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            IconButton(
                              onPressed: () => _toggleFavorite(song),
                              icon: Icon(
                                _isFavorite
                                    ? Icons.favorite
                                    : Icons.favorite_border,
                                color: _isFavorite
                                    ? Colors.redAccent
                                    : playerIcon,
                                size: 27,
                              ),
                            ),
                            const SizedBox(width: 12),
                            IconButton(
                              onPressed: () =>
                                  _showAddToPlaylistDialog(song),
                              icon: Icon(
                                Icons.playlist_add,
                                color: playerIcon,
                                size: 30,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 25),

                  // Progress slider
                  StreamBuilder<Duration>(
                    stream: _audioService.player.positionStream,
                    builder: (context, positionSnapshot) {
                      final position =
                          positionSnapshot.data ?? Duration.zero;

                      return StreamBuilder<Duration?>(
                        stream: _audioService.player.durationStream,
                        builder: (context, durationSnapshot) {
                          final duration = durationSnapshot.data ??
                              Duration(
                                milliseconds: song.duration ?? 0,
                              );

                          final totalMilliseconds =
                              duration.inMilliseconds;

                          int currentMilliseconds =
                              position.inMilliseconds;

                          if (currentMilliseconds < 0) {
                            currentMilliseconds = 0;
                          }

                          if (currentMilliseconds > totalMilliseconds) {
                            currentMilliseconds = totalMilliseconds;
                          }

                          return Column(
                            children: [
                              Slider(
                                value: totalMilliseconds > 0
                                    ? currentMilliseconds.toDouble()
                                    : 0.0,
                                min: 0.0,
                                max: totalMilliseconds > 0
                                    ? totalMilliseconds.toDouble()
                                    : 1.0,
                                activeColor: purpleColor,
                                inactiveColor: isDark
                                    ? Colors.white24
                                    : Colors.black12,
                                onChanged: totalMilliseconds <= 0
                                    ? null
                                    : (value) {
                                        _audioService.player.seek(
                                          Duration(
                                            milliseconds: value.toInt(),
                                          ),
                                        );
                                      },
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      _formatDuration(position),
                                      style: TextStyle(
                                        color: secondaryText,
                                        fontSize: 12,
                                      ),
                                    ),
                                    Text(
                                      _formatDuration(duration),
                                      style: TextStyle(
                                        color: secondaryText,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          );
                        },
                      );
                    },
                  ),

                  const SizedBox(height: 25),

                  // Playback controls
                  StreamBuilder<bool>(
                    stream: _audioService.player.playingStream,
                    builder: (context, snapshot) {
                      final isPlaying = snapshot.data ?? false;

                      return Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          IconButton(
                            onPressed: () async {
                              await _audioService.playPreviousSong();
                            },
                            icon: Icon(
                              Icons.skip_previous_rounded,
                              color: primaryText,
                              size: 42,
                            ),
                          ),
                          IconButton(
                            onPressed: () {
                              _seekBy(const Duration(seconds: -10));
                            },
                            icon: Icon(
                              Icons.replay_10,
                              color: primaryText,
                              size: 32,
                            ),
                          ),
                          Container(
                            height: 70,
                            width: 70,
                            decoration: const BoxDecoration(
                              color: purpleColor,
                              shape: BoxShape.circle,
                            ),
                            child: IconButton(
                              onPressed: () async {
                                await _audioService.togglePlayback();
                              },
                              icon: Icon(
                                isPlaying ? Icons.pause : Icons.play_arrow,
                                color: Colors.white,
                                size: 38,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: () {
                              _seekBy(const Duration(seconds: 10));
                            },
                            icon: Icon(
                              Icons.forward_10,
                              color: primaryText,
                              size: 32,
                            ),
                          ),
                          IconButton(
                            onPressed: () async {
                              await _audioService.playNextSong();
                            },
                            icon: Icon(
                              Icons.skip_next_rounded,
                              color: primaryText,
                              size: 42,
                            ),
                          ),
                        ],
                      );
                    },
                  ),

                  const Spacer(),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
