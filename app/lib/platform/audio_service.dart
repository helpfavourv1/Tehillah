import 'package:audioplayers/audioplayers.dart';
import 'package:tehillah/core/ports/audio_port.dart';
import 'package:tehillah/core/ports/log_port.dart';

/// Sound effects, the menu loop and the crowd murmur. One low-latency player
/// per effect, so a kick never waits for a file to load. The files are
/// synthesised by tools/gen_audio.py; a missing file is a quiet no-op, logged
/// once.
final class AudioService implements AudioPort {
  AudioService({LogPort? log}) : _log = log;

  static const String menuLoopAsset = 'audio/menu_loop.wav';
  static const String crowdLoopAsset = 'audio/crowd_loop.wav';
  static const double _loopVolume = 0.35;
  static const double _crowdVolume = 0.30;

  /// The asset a sound effect plays, relative to the `assets/` folder.
  static String assetFor(SoundEffect effect) => 'audio/${effect.name}.wav';

  final LogPort? _log;
  final Map<SoundEffect, AudioPlayer> _players = <SoundEffect, AudioPlayer>{};
  AudioPlayer? _loop;
  AudioPlayer? _crowd;
  bool _crowdWanted = false;
  bool _sound = true;
  bool _music = true;
  bool _loopWanted = false;
  bool _suspended = false;
  final Set<String> _reported = <String>{};

  // Mix with other apps' audio instead of taking over: a player who listens to
  // music keeps it. Sound effects never request audio focus.
  final AudioContext _context = AudioContext(
    android: const AudioContextAndroid(audioFocus: AndroidAudioFocus.none),
    iOS: AudioContextIOS(category: AVAudioSessionCategory.ambient),
  );

  void _report(String what, Object error) {
    if (_reported.add(what)) {
      _log?.log(LogLevel.warning, 'audio', '$what unavailable: $error');
    }
  }

  @override
  Future<void> preload() async {
    for (final SoundEffect effect in SoundEffect.values) {
      try {
        final AudioPlayer player = AudioPlayer();
        await player.setPlayerMode(PlayerMode.lowLatency);
        await player.setAudioContext(_context);
        await player.setReleaseMode(ReleaseMode.stop);
        await player.setSource(AssetSource(assetFor(effect)));
        _players[effect] = player;
      } on Object catch (error) {
        _report(effect.name, error);
      }
    }
  }

  @override
  Future<void> play(SoundEffect effect) async {
    final AudioPlayer? player = _players[effect];
    if (!_sound || _suspended || player == null) {
      return;
    }
    try {
      await player.stop();
      await player.resume();
    } on Object catch (error) {
      _report(effect.name, error);
    }
  }

  @override
  Future<void> startMenuLoop() async {
    _loopWanted = true;
    if (!_music || _suspended) {
      return;
    }
    try {
      AudioPlayer? loop = _loop;
      if (loop == null) {
        loop = AudioPlayer();
        await loop.setAudioContext(_context);
        await loop.setReleaseMode(ReleaseMode.loop);
        await loop.setVolume(_loopVolume);
        _loop = loop;
      }
      await loop.play(AssetSource(menuLoopAsset));
    } on Object catch (error) {
      _report('menu loop', error);
    }
  }

  @override
  Future<void> stopMenuLoop() async {
    _loopWanted = false;
    try {
      await _loop?.stop();
    } on Object catch (error) {
      _report('menu loop', error);
    }
  }

  @override
  Future<void> startCrowdLoop() async {
    _crowdWanted = true;
    if (!_sound || _suspended) {
      return;
    }
    try {
      AudioPlayer? crowd = _crowd;
      if (crowd == null) {
        crowd = AudioPlayer();
        await crowd.setAudioContext(_context);
        await crowd.setReleaseMode(ReleaseMode.loop);
        await crowd.setVolume(_crowdVolume);
        _crowd = crowd;
      }
      await crowd.play(AssetSource(crowdLoopAsset));
    } on Object catch (error) {
      _report('crowd loop', error);
    }
  }

  @override
  Future<void> stopCrowdLoop() async {
    _crowdWanted = false;
    try {
      await _crowd?.stop();
    } on Object catch (error) {
      _report('crowd loop', error);
    }
  }

  @override
  void suspend() {
    _suspended = true;
    _loop?.stop().ignore();
    _crowd?.stop().ignore();
    for (final AudioPlayer player in _players.values) {
      player.stop().ignore();
    }
  }

  @override
  void resume() {
    if (!_suspended) {
      return;
    }
    _suspended = false;
    if (_loopWanted) {
      startMenuLoop().ignore();
    }
    if (_crowdWanted) {
      startCrowdLoop().ignore();
    }
  }

  @override
  void setSoundEnabled({required bool enabled}) {
    _sound = enabled;
    if (!enabled) {
      _crowd?.stop().ignore();
    } else if (_crowdWanted) {
      startCrowdLoop().ignore();
    }
  }

  @override
  void setMusicEnabled({required bool enabled}) {
    _music = enabled;
    if (!enabled) {
      _loop?.stop().ignore();
    } else if (_loopWanted) {
      startMenuLoop().ignore();
    }
  }

  @override
  Future<void> dispose() async {
    for (final AudioPlayer player in _players.values) {
      await player.dispose();
    }
    _players.clear();
    await _loop?.dispose();
    _loop = null;
    await _crowd?.dispose();
    _crowd = null;
  }
}
