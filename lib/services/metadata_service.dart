
import 'package:media_metadata/media_metadata.dart';

class SongMetadataService {
  Future<Metadata?> getMetadata(String filePath) async {
    try {
      if (filePath.isEmpty || !MediaMetadata.isSupported(filePath)) {
        return null;
      }

      return await MediaMetadata.read(filePath);
    } catch (e) {
      print('Error reading song metadata: $e');
      return null;
    }
  }
}
