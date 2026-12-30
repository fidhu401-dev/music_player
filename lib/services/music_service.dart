
import 'package:on_audio_query/on_audio_query.dart';
import 'package:media_metadata/media_metadata.dart';

class MusicService {
  final OnAudioQuery _audioQuery = OnAudioQuery();

  Future<bool> requestPermission() async {
    bool permissionGranted =
        await _audioQuery.permissionsStatus();

    if (!permissionGranted) {
      permissionGranted =
          await _audioQuery.permissionsRequest();
    }

    return permissionGranted;
  }

  Future<List<SongModel>> getSongs() async {
    final songs = await _audioQuery.querySongs(
      sortType: SongSortType.TITLE,
      orderType: OrderType.ASC_OR_SMALLER,
      uriType: UriType.EXTERNAL,
      ignoreCase: true,
    );

    return songs;
  }

  // Reads metadata directly from the audio file.
  Future<Metadata?> getFileMetadata(String filePath) async {
    try {
      if (!MediaMetadata.isSupported(filePath)) {
        return null;
      }

      return await MediaMetadata.read(filePath);
    } catch (e) {
      print('Error reading audio metadata: $e');
      return null;
    }
  }
}
