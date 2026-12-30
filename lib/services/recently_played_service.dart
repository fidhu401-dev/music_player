
import 'package:shared_preferences/shared_preferences.dart';

class RecentlyPlayedService {
  static const String _recentKey = 'recently_played_song_ids';
  static const int _maxSongs = 20;

  Future<List<int>> getRecentlyPlayed() async {
    final prefs = await SharedPreferences.getInstance();

    final ids = prefs.getStringList(_recentKey) ?? [];

    final uniqueIds = <int>{};

    for (final id in ids) {
      final songId = int.tryParse(id);

      if (songId != null) {
        uniqueIds.add(songId);
      }
    }

    return uniqueIds.toList();
  }

  Future<void> addRecentlyPlayed(int songId) async {
    final prefs = await SharedPreferences.getInstance();

    final ids = prefs.getStringList(_recentKey) ?? [];

    // Remove the song if it already exists.
    ids.remove(songId.toString());

    // Add the song at the beginning.
    ids.insert(0, songId.toString());

    // Remove any existing duplicates.
    final uniqueIds = <String>[];

    for (final id in ids) {
      if (!uniqueIds.contains(id)) {
        uniqueIds.add(id);
      }
    }

    // Keep only the latest 20 songs.
    final updatedIds = uniqueIds.take(_maxSongs).toList();

    await prefs.setStringList(_recentKey, updatedIds);
  }

  Future<void> clearRecentlyPlayed() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.remove(_recentKey);
  }
}
