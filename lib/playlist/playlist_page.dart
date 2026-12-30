
import 'package:flutter/material.dart';
import 'package:music/playlist/playlist_service.dart';
import 'package:music/playlist/playlist_detail_page.dart';

const Color backgroundColor = Color(0xFF080811);
const Color cardColor = Color(0xFF171725);
const Color purpleColor = Color(0xFF941BFF);

class PlaylistPage extends StatefulWidget {
  const PlaylistPage({super.key});

  @override
  State<PlaylistPage> createState() => _PlaylistPageState();
}

class _PlaylistPageState extends State<PlaylistPage> {
  final PlaylistService _playlistService = PlaylistService();

  List<String> _playlists = [];
  Map<String, int> _playlistCounts = {};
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
    _loadPlaylists();
  }

  Future<void> _loadPlaylists() async {
    try {
      final playlists = await _playlistService.getPlaylists();

      final counts = <String, int>{};

      for (final playlist in playlists) {
        final songIds =
            await _playlistService.getPlaylistSongIds(playlist);

        counts[playlist] = songIds.length;
      }

      if (!mounted) return;

      setState(() {
        _playlists = playlists;
        _playlistCounts = counts;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error loading playlists: $e');

      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _showCreatePlaylistDialog() async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => const _CreatePlaylistDialog(),
    );

    if (name == null || name.trim().isEmpty) return;

    try {
      final created = await _playlistService.createPlaylist(name);

      if (!mounted) return;

      if (created) {
        await _loadPlaylists();

        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Playlist created successfully!'),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Playlist already exists!'),
          ),
        );
      }
    } catch (e) {
      debugPrint('Error creating playlist: $e');
    }
  }

  Future<void> _deletePlaylist(String name) async {
    try {
      await _playlistService.deletePlaylist(name);

      if (!mounted) return;

      await _loadPlaylists();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Playlist deleted'),
        ),
      );
    } catch (e) {
      debugPrint('Error deleting playlist: $e');
    }
  }

  Future<void> _openPlaylist(String playlist) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PlaylistDetailPage(
          playlistName: playlist,
        ),
      ),
    );

    if (mounted) {
      await _loadPlaylists();
    }
  }

  void _confirmDelete(String name) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: _cardBackground,
          title: Text(
            'Delete Playlist?',
            style: TextStyle(color: _primaryText),
          ),
          content: Text(
            'Do you want to delete "$name"?',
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
                _deletePlaylist(name);
              },
              child: const Text(
                'Delete',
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
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'My Playlists',
                style: TextStyle(
                  color: _primaryText,
                  fontSize: 27,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${_playlists.length} playlists',
                style: TextStyle(
                  color: _secondaryText,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 25),
              Expanded(
                child: _isLoading
                    ? const Center(
                        child: CircularProgressIndicator(
                          color: purpleColor,
                        ),
                      )
                    : _playlists.isEmpty
                        ? _buildEmptyState()
                        : _buildPlaylistList(),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showCreatePlaylistDialog,
        backgroundColor: purpleColor,
        foregroundColor: Colors.white,
        tooltip: 'Create Playlist',
        child: const Icon(Icons.add, size: 30),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.queue_music,
            size: 75,
            color: purpleColor,
          ),
          const SizedBox(height: 18),
          Text(
            'No Playlists Yet',
            style: TextStyle(
              color: _primaryText,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Create your first playlist and organize your music.',
            textAlign: TextAlign.center,
            style: TextStyle(color: _secondaryText),
          ),
          const SizedBox(height: 22),
          ElevatedButton.icon(
            onPressed: _showCreatePlaylistDialog,
            icon: const Icon(Icons.add),
            label: const Text('Create Playlist'),
            style: ElevatedButton.styleFrom(
              backgroundColor: purpleColor,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlaylistList() {
    return ListView.builder(
      itemCount: _playlists.length,
      itemBuilder: (context, index) {
        final playlist = _playlists[index];
        final songCount = _playlistCounts[playlist] ?? 0;

        return Container(
          margin: const EdgeInsets.only(bottom: 14),
          decoration: BoxDecoration(
            color: _cardBackground,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => _openPlaylist(playlist),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Container(
                          height: 55,
                          width: 55,
                          decoration: BoxDecoration(
                            color: purpleColor.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.queue_music,
                            color: purpleColor,
                            size: 30,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              Text(
                                playlist,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: _primaryText,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                '$songCount ${songCount == 1 ? 'song' : 'songs'}',
                                style: TextStyle(
                                  color: _secondaryText,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.chevron_right,
                          color: _secondaryText,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              IconButton(
                onPressed: () => _confirmDelete(playlist),
                icon: Icon(
                  Icons.delete_outline,
                  color: _secondaryText,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _CreatePlaylistDialog extends StatefulWidget {
  const _CreatePlaylistDialog();

  @override
  State<_CreatePlaylistDialog> createState() =>
      _CreatePlaylistDialogState();
}

class _CreatePlaylistDialogState
    extends State<_CreatePlaylistDialog> {
  late final TextEditingController _controller;

  bool get _isDark =>
      Theme.of(context).brightness == Brightness.dark;

  Color get _dialogBackground =>
      _isDark ? cardColor : Colors.white;

  Color get _fieldBackground =>
      _isDark ? backgroundColor : const Color(0xFFF5F5FA);

  Color get _primaryText =>
      _isDark ? Colors.white : const Color(0xFF171725);

  Color get _secondaryText =>
      _isDark ? Colors.white54 : Colors.black54;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: _dialogBackground,
      title: Text(
        'Create Playlist',
        style: TextStyle(color: _primaryText),
      ),
      content: TextField(
        controller: _controller,
        autofocus: true,
        style: TextStyle(color: _primaryText),
        decoration: InputDecoration(
          hintText: 'Enter playlist name',
          hintStyle: TextStyle(color: _secondaryText),
          filled: true,
          fillColor: _fieldBackground,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(
            'Cancel',
            style: TextStyle(color: _secondaryText),
          ),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: purpleColor,
            foregroundColor: Colors.white,
          ),
          onPressed: () {
            Navigator.pop(context, _controller.text.trim());
          },
          child: const Text('Create'),
        ),
      ],
    );
  }
}
