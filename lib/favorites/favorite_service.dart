
import 'package:shared_preferences/shared_preferences.dart';

class FavoritesService {
  static const String _favoritesKey = 'favorite_song_ids';

  Future<Set<int>> getFavorites() async {
    final prefs = await SharedPreferences.getInstance();

    final favoriteIds = prefs.getStringList(_favoritesKey) ?? [];

    return favoriteIds
        .map((id) => int.tryParse(id))
        .whereType<int>()
        .toSet();
  }

  Future<bool> isFavorite(int songId) async {
    final favorites = await getFavorites();
    return favorites.contains(songId);
  }

  Future<void> addFavorite(int songId) async {
    final favorites = await getFavorites();

    favorites.add(songId);

    final prefs = await SharedPreferences.getInstance();

    await prefs.setStringList(
      _favoritesKey,
      favorites.map((id) => id.toString()).toList(),
    );
  }

  Future<void> removeFavorite(int songId) async {
    final favorites = await getFavorites();

    favorites.remove(songId);

    final prefs = await SharedPreferences.getInstance();

    await prefs.setStringList(
      _favoritesKey,
      favorites.map((id) => id.toString()).toList(),
    );
  }

  Future<void> toggleFavorite(int songId) async {
    final isFav = await isFavorite(songId);

    if (isFav) {
      await removeFavorite(songId);
    } else {
      await addFavorite(songId);
    }
  }
}
