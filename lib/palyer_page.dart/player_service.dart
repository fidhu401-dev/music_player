
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:on_audio_query/on_audio_query.dart';

import '../services/recently_played_service.dart';

class AudioPlayerService {
  static final AudioPlayerService _instance =
      AudioPlayerService._internal();

  factory AudioPlayerService() => _instance;

  AudioPlayerService._internal() {
    _player.playerStateStream.listen((state) {
      if (state.processingState == ProcessingState.completed &&
          _queue.isNotEmpty &&
          !_isAdvancing) {
        _playNextSong();
      }
    });
  }

  final AudioPlayer _player = AudioPlayer();

  final ValueNotifier<SongModel?> currentSong =
      ValueNotifier<SongModel?>(null);

  final RecentlyPlayedService _recentService =
      RecentlyPlayedService();

  List<SongModel> _queue = [];
  int _queueIndex = 0;
  int _requestId = 0;

  bool _isAdvancing = false;

  Future<void> _playbackQueue = Future<void>.value();

  AudioPlayer get player => _player;

  Future<void> playSong(
    SongModel song, {
    List<SongModel>? queue,
  }) async {
    if (song.data.isEmpty) return;

    final validSongs = (queue ?? [song])
        .where((item) => item.data.isNotEmpty)
        .toList();

    if (validSongs.isEmpty) return;

    final index = validSongs.indexWhere(
      (item) => item.id == song.id,
    );

    if (index == -1) return;

    final requestId = ++_requestId;

    _queue = validSongs;
    _queueIndex = index;

    await _playQueueSongAt(index, requestId);
  }

  Future<void> playShuffledSongs(List<SongModel> songs) async {
    final shuffledSongs = songs
        .where((song) => song.data.isNotEmpty)
        .toList();

    if (shuffledSongs.isEmpty) return;

    shuffledSongs.shuffle();

    final requestId = ++_requestId;

    _queue = shuffledSongs;
    _queueIndex = 0;

    await _playQueueSongAt(0, requestId);
  }

  Future<void> _playQueueSongAt(
    int index,
    int requestId,
  ) {
    if (index < 0 || index >= _queue.length) {
      return Future<void>.value();
    }

    final song = _queue[index];

    final operation = _playbackQueue.then((_) async {
      if (requestId != _requestId) return;

      try {
        await _player.stop();

        if (requestId != _requestId) return;

        await _player.setFilePath(song.data);

        if (requestId != _requestId) return;

        _queueIndex = index;
        currentSong.value = song;

        await _recentService.addRecentlyPlayed(song.id);

        if (requestId != _requestId) return;

        // Start playback without blocking the playback queue.
        unawaited(
          _player.play().catchError((Object error) {
            debugPrint('Audio playback error: $error');
          }),
        );
      } catch (error) {
        debugPrint('Audio loading error: $error');
      }
    });

    _playbackQueue = operation;

    return operation;
  }

  Future<void> playNextSong() async {
    if (_queue.isEmpty) return;

    final nextIndex = (_queueIndex + 1) % _queue.length;
    final requestId = _requestId;

    await _playQueueSongAt(nextIndex, requestId);
  }

  Future<void> playPreviousSong() async {
    if (_queue.isEmpty) return;

    final previousIndex =
        (_queueIndex - 1 + _queue.length) % _queue.length;

    final requestId = _requestId;

    await _playQueueSongAt(previousIndex, requestId);
  }

  Future<void> _playNextSong() async {
    if (_isAdvancing || _queue.isEmpty) return;

    _isAdvancing = true;

    try {
      await playNextSong();
    } catch (error) {
      debugPrint('Error playing next song: $error');
    } finally {
      _isAdvancing = false;
    }
  }

  Future<void> pauseSong() async {
    await _player.pause();
  }

  Future<void> resumeSong() async {
    await _player.play();
  }

  Future<void> togglePlayback() async {
    if (_player.playing) {
      await pauseSong();
    } else if (currentSong.value != null) {
      await resumeSong();
    }
  }

  Future<void> stopSong() async {
    final requestId = ++_requestId;

    _queue = [];
    _queueIndex = 0;
    currentSong.value = null;

    final operation = _playbackQueue.then((_) async {
      if (requestId == _requestId) {
        await _player.stop();
      }
    });

    _playbackQueue = operation;

    await operation;
  }
}
