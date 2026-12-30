
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart';

class PlaylistService {
  static const String _playlistKey = 'music_playlists';
  static const String _playlistDataKey = 'music_playlists_data';

  // Read playlists and migrate old storage if necessary.
  Future<List<Map<String, dynamic>>> _getPlaylistData() async {
    final prefs = await SharedPreferences.getInstance();

    final savedData = prefs.get(_playlistDataKey);

    if (savedData is String && savedData.isNotEmpty) {
      try {
        final decoded = jsonDecode(savedData);

        if (decoded is List) {
          final List<Map<String, dynamic>> playlists = decoded
              .whereType<Map>()
              .map<Map<String, dynamic>>((item) {
            final rawSongIds = item['songIds'];

            return <String, dynamic>{
              'name': item['name']?.toString().trim() ?? '',
              'songIds': rawSongIds is List
                  ? rawSongIds
                      .whereType<num>()
                      .map((id) => id.toInt())
                      .toSet()
                      .toList()
                  : <int>[],
            };
          }).where((item) {
            return (item['name'] as String).isNotEmpty;
          }).toList();

          return playlists;
        }
      } catch (e) {
        debugPrint('Invalid playlist data: $e');
        await prefs.remove(_playlistDataKey);
      }
    } else if (savedData != null) {
      await prefs.remove(_playlistDataKey);
    }

    // Migrate old playlist names.
    final oldData = prefs.get(_playlistKey);

    final oldPlaylists = oldData is List
        ? oldData.whereType<String>().toList()
        : <String>[];

    final List<Map<String, dynamic>> migratedPlaylists =
        oldPlaylists.map((name) {
      return <String, dynamic>{
        'name': name.trim(),
        'songIds': <int>[],
      };
    }).where((playlist) {
      return (playlist['name'] as String).isNotEmpty;
    }).toList();

    await _savePlaylistData(migratedPlaylists);

    return migratedPlaylists;
  }

  // Save playlist data.
  Future<void> _savePlaylistData(
    List<Map<String, dynamic>> playlists,
  ) async {
    final prefs = await SharedPreferences.getInstance();

    final success = await prefs.setString(
      _playlistDataKey,
      jsonEncode(playlists),
    );

    if (!success) {
      throw Exception('Failed to save playlist data.');
    }
  }

  // Get all playlist names.
  Future<List<String>> getPlaylists() async {
    final playlists = await _getPlaylistData();

    return playlists
        .map((playlist) => playlist['name'] as String)
        .toList();
  }

  // Create a new playlist.
  Future<bool> createPlaylist(String name) async {
    final trimmedName = name.trim();

    if (trimmedName.isEmpty) {
      return false;
    }

    final playlists = await _getPlaylistData();

    final alreadyExists = playlists.any(
      (playlist) =>
          (playlist['name'] as String).toLowerCase() ==
          trimmedName.toLowerCase(),
    );

    if (alreadyExists) {
      return false;
    }

    // Explicit map type prevents the previous type error.
    playlists.add(<String, dynamic>{
      'name': trimmedName,
      'songIds': <int>[],
    });

    await _savePlaylistData(playlists);

    return true;
  }

  // Get song IDs belonging to a playlist.
  Future<List<int>> getPlaylistSongIds(String playlistName) async {
    final playlists = await _getPlaylistData();

    final index = playlists.indexWhere(
      (playlist) =>
          (playlist['name'] as String).toLowerCase() ==
          playlistName.toLowerCase(),
    );

    if (index == -1) {
      return [];
    }

    return List<int>.from(
      playlists[index]['songIds'] as List,
    );
  }

  // Add a song to a playlist.
  Future<bool> addSongToPlaylist(
    String playlistName,
    int songId,
  ) async {
    final playlists = await _getPlaylistData();

    final index = playlists.indexWhere(
      (playlist) =>
          (playlist['name'] as String).toLowerCase() ==
          playlistName.toLowerCase(),
    );

    if (index == -1) {
      return false;
    }

    final songIds = List<int>.from(
      playlists[index]['songIds'] as List,
    );

    // Prevent duplicate songs.
    if (songIds.contains(songId)) {
      return false;
    }

    songIds.add(songId);

    playlists[index]['songIds'] = songIds;

    await _savePlaylistData(playlists);

    return true;
  }

  // Remove a song from a playlist.
  Future<void> removeSongFromPlaylist(
    String playlistName,
    int songId,
  ) async {
    final playlists = await _getPlaylistData();

    final index = playlists.indexWhere(
      (playlist) =>
          (playlist['name'] as String).toLowerCase() ==
          playlistName.toLowerCase(),
    );

    if (index == -1) {
      return;
    }

    final songIds = List<int>.from(
      playlists[index]['songIds'] as List,
    );

    songIds.remove(songId);

    playlists[index]['songIds'] = songIds;

    await _savePlaylistData(playlists);
  }

  // Delete a playlist.
  Future<void> deletePlaylist(String name) async {
    final playlists = await _getPlaylistData();

    playlists.removeWhere(
      (playlist) =>
          (playlist['name'] as String).toLowerCase() ==
          name.toLowerCase(),
    );

    await _savePlaylistData(playlists);
  }
}
