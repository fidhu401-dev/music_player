
import 'package:flutter/material.dart';
import 'package:on_audio_query/on_audio_query.dart';

import 'playlist_service.dart';
import '../services/music_service.dart';

const Color backgroundColor = Color(0xFF080811);
const Color cardColor = Color(0xFF171725);
const Color purpleColor = Color(0xFF941BFF);

class PlaylistDetailPage extends StatefulWidget {
  final String playlistName;

  const PlaylistDetailPage({
    super.key,
    required this.playlistName,
  });

  @override
  State<PlaylistDetailPage> createState() =>
      _PlaylistDetailPageState();
}

class _PlaylistDetailPageState extends State<PlaylistDetailPage> {
  final PlaylistService _playlistService = PlaylistService();
  final MusicService _musicService = MusicService();

  List<SongModel> _songs = [];
  bool _isLoading = true;

  bool get _isDark =>
      Theme.of(context).brightness == Brightness.dark;

  Color get _pageBackground =>
      _isDark ? backgroundColor : const Color(0xFFF5F5FA);

  Color get _cardBackground =>
      _isDark ? cardColor : Colors.white;

  Color get _primaryText =>
      _isDark ? Colors.white : const Color(0xFF171725);

  Color get _secondaryText =>
      _isDark ? Colors.white54 : Colors.black54;

  @override
  void initState() {
    super.initState();
    _loadPlaylistSongs();
  }

  Future<void> _loadPlaylistSongs() async {
    setState(() => _isLoading = true);

    try {
      final permissionGranted =
          await _musicService.requestPermission();

      if (!permissionGranted) {
        if (!mounted) return;
        setState(() => _isLoading = false);
        return;
      }

      final songIds = await _playlistService
          .getPlaylistSongIds(widget.playlistName);

      final allSongs = await _musicService.getSongs();

      final songs = allSongs.where(
        (song) => songIds.contains(song.id),
      ).toList();

      if (!mounted) return;

      setState(() {
        _songs = songs;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error loading playlist songs: $e');

      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _openAddSongsPage() async {
    final added = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => AddSongsPage(
          playlistName: widget.playlistName,
        ),
      ),
    );

    if (added == true && mounted) {
      await _loadPlaylistSongs();
    }
  }

  Future<void> _removeSong(SongModel song) async {
    await _playlistService.removeSongFromPlaylist(
      widget.playlistName,
      song.id,
    );

    if (!mounted) return;

    await _loadPlaylistSongs();

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Song removed from playlist'),
      ),
    );
  }

  void _confirmRemoveSong(SongModel song) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: _cardBackground,
          title: Text(
            'Remove Song?',
            style: TextStyle(color: _primaryText),
          ),
          content: Text(
            'Remove "${song.title}" from this playlist?',
            style: TextStyle(color: _secondaryText),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(
                'Cancel',
                style: TextStyle(color: _secondaryText),
              ),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                _removeSong(song);
              },
              child: const Text(
                'Remove',
                style: TextStyle(color: Colors.redAccent),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _pageBackground,
      appBar: AppBar(
        backgroundColor: _pageBackground,
        foregroundColor: _primaryText,
        elevation: 0,
        title: Text(
          widget.playlistName,
          style: TextStyle(color: _primaryText),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${_songs.length} ${_songs.length == 1 ? 'song' : 'songs'}',
                      style: TextStyle(
                        color: _secondaryText,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: _openAddSongsPage,
                    icon: const Icon(Icons.add),
                    label: const Text('Add Songs'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: purpleColor,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _isLoading
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: purpleColor,
                      ),
                    )
                  : _songs.isEmpty
                      ? _buildEmptyState()
                      : ListView.builder(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                          ),
                          itemCount: _songs.length,
                          itemBuilder: (context, index) {
                            final song = _songs[index];

                            return Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              decoration: BoxDecoration(
                                color: _cardBackground,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: ListTile(
                                contentPadding:
                                    const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 5,
                                ),
                                leading: QueryArtworkWidget(
                                  id: song.id,
                                  type: ArtworkType.AUDIO,
                                  artworkWidth: 50,
                                  artworkHeight: 50,
                                  artworkBorder:
                                      BorderRadius.circular(8),
                                  nullArtworkWidget: Container(
                                    width: 50,
                                    height: 50,
                                    decoration: BoxDecoration(
                                      color: purpleColor.withValues(
                                        alpha: 0.2,
                                      ),
                                      borderRadius:
                                          BorderRadius.circular(8),
                                    ),
                                    child: const Icon(
                                      Icons.music_note,
                                      color: purpleColor,
                                    ),
                                  ),
                                ),
                                title: Text(
                                  song.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: _primaryText,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: Text(
                                  song.artist ?? 'Unknown Artist',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: _secondaryText,
                                  ),
                                ),
                                trailing: IconButton(
                                  onPressed: () =>
                                      _confirmRemoveSong(song),
                                  icon: const Icon(
                                    Icons.remove_circle_outline,
                                    color: Colors.redAccent,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.music_off,
            color: purpleColor,
            size: 70,
          ),
          const SizedBox(height: 15),
          Text(
            'No Songs Added',
            style: TextStyle(
              color: _primaryText,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Add songs from your device to this playlist.',
            style: TextStyle(color: _secondaryText),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: _openAddSongsPage,
            icon: const Icon(Icons.add),
            label: const Text('Add Songs'),
            style: ElevatedButton.styleFrom(
              backgroundColor: purpleColor,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

// Screen for selecting songs from the device.
class AddSongsPage extends StatefulWidget {
  final String playlistName;

  const AddSongsPage({
    super.key,
    required this.playlistName,
  });

  @override
  State<AddSongsPage> createState() => _AddSongsPageState();
}

class _AddSongsPageState extends State<AddSongsPage> {
  final PlaylistService _playlistService = PlaylistService();
  final MusicService _musicService = MusicService();

  List<SongModel> _songs = [];
  Set<int> _existingSongIds = {};
  final Set<int> _selectedSongIds = {};

  bool _isLoading = true;
  bool _isSaving = false;
  String _searchQuery = '';

  bool get _isDark =>
      Theme.of(context).brightness == Brightness.dark;

  Color get _pageBackground =>
      _isDark ? backgroundColor : const Color(0xFFF5F5FA);

  Color get _cardBackground =>
      _isDark ? cardColor : Colors.white;

  Color get _fieldBackground =>
      _isDark ? cardColor : const Color(0xFFEEEEF5);

  Color get _primaryText =>
      _isDark ? Colors.white : const Color(0xFF171725);

  Color get _secondaryText =>
      _isDark ? Colors.white54 : Colors.black54;

  @override
  void initState() {
    super.initState();
    _loadSongs();
  }

  Future<void> _loadSongs() async {
    try {
      final permissionGranted =
          await _musicService.requestPermission();

      if (!permissionGranted) {
        if (!mounted) return;

        setState(() => _isLoading = false);

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Music permission is required.'),
          ),
        );
        return;
      }

      final results = await Future.wait([
        _musicService.getSongs(),
        _playlistService.getPlaylistSongIds(widget.playlistName),
      ]);

      final songs = results[0] as List<SongModel>;
      final existingIds = results[1] as List<int>;

      if (!mounted) return;

      setState(() {
        _songs = songs;
        _existingSongIds = existingIds.toSet();
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error loading device songs: $e');

      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  List<SongModel> get _filteredSongs {
    if (_searchQuery.trim().isEmpty) return _songs;

    final query = _searchQuery.toLowerCase();

    return _songs.where((song) {
      return song.title.toLowerCase().contains(query) ||
          (song.artist ?? '').toLowerCase().contains(query);
    }).toList();
  }

  Future<void> _saveSelectedSongs() async {
    if (_selectedSongIds.isEmpty || _isSaving) return;

    setState(() => _isSaving = true);

    try {
      for (final songId in _selectedSongIds) {
        await _playlistService.addSongToPlaylist(
          widget.playlistName,
          songId,
        );
      }

      if (!mounted) return;

      Navigator.pop(context, true);
    } catch (e) {
      debugPrint('Error adding songs: $e');

      if (!mounted) return;

      setState(() => _isSaving = false);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not add songs. Please try again.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final filteredSongs = _filteredSongs;

    return Scaffold(
      backgroundColor: _pageBackground,
      appBar: AppBar(
        backgroundColor: _pageBackground,
        foregroundColor: _primaryText,
        elevation: 0,
        title: Text(
          'Add Songs',
          style: TextStyle(color: _primaryText),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              onChanged: (value) {
                setState(() => _searchQuery = value);
              },
              style: TextStyle(color: _primaryText),
              decoration: InputDecoration(
                hintText: 'Search songs...',
                hintStyle: TextStyle(color: _secondaryText),
                prefixIcon: Icon(
                  Icons.search,
                  color: _secondaryText,
                ),
                filled: true,
                fillColor: _fieldBackground,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(
                      color: purpleColor,
                    ),
                  )
                : filteredSongs.isEmpty
                    ? Center(
                        child: Text(
                          'No songs found',
                          style: TextStyle(color: _secondaryText),
                        ),
                      )
                    : ListView.builder(
                        itemCount: filteredSongs.length,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                        ),
                        itemBuilder: (context, index) {
                          final song = filteredSongs[index];
                          final alreadyAdded =
                              _existingSongIds.contains(song.id);
                          final selected =
                              _selectedSongIds.contains(song.id);

                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            decoration: BoxDecoration(
                              color: _cardBackground,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: CheckboxListTile(
                              value: alreadyAdded || selected,
                              onChanged: alreadyAdded
                                  ? null
                                  : (value) {
                                      setState(() {
                                        if (value == true) {
                                          _selectedSongIds.add(song.id);
                                        } else {
                                          _selectedSongIds.remove(song.id);
                                        }
                                      });
                                    },
                              activeColor: purpleColor,
                              checkColor: Colors.white,
                              controlAffinity:
                                  ListTileControlAffinity.trailing,
                              secondary: QueryArtworkWidget(
                                id: song.id,
                                type: ArtworkType.AUDIO,
                                artworkWidth: 48,
                                artworkHeight: 48,
                                artworkBorder:
                                    BorderRadius.circular(8),
                                nullArtworkWidget: Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: purpleColor.withValues(
                                      alpha: 0.2,
                                    ),
                                    borderRadius:
                                        BorderRadius.circular(8),
                                  ),
                                  child: const Icon(
                                    Icons.music_note,
                                    color: purpleColor,
                                  ),
                                ),
                              ),
                              title: Text(
                                song.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: alreadyAdded
                                      ? _secondaryText
                                      : _primaryText,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              subtitle: Text(
                                alreadyAdded
                                    ? 'Already added'
                                    : song.artist ?? 'Unknown Artist',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: _secondaryText,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _selectedSongIds.isEmpty || _isSaving
                      ? null
                      : _saveSelectedSongs,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: purpleColor,
                    disabledBackgroundColor: purpleColor.withValues(
                      alpha: 0.3,
                    ),
                    foregroundColor: Colors.white,
                  ),
                  child: _isSaving
                      ? const SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          'Add ${_selectedSongIds.length} Selected Songs',
                        ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
