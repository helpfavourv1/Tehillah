enum SoundEffect { kick, net, glove, goal, save, post, miss, whistle, selah, tap }

abstract interface class AudioPort {
  Future<void> preload();

  Future<void> play(SoundEffect effect);

  Future<void> startMenuLoop();

  Future<void> stopMenuLoop();

  /// The stadium's murmur, kept under a match. Follows the sound switch.
  Future<void> startCrowdLoop();

  Future<void> stopCrowdLoop();

  void setSoundEnabled({required bool enabled});

  void setMusicEnabled({required bool enabled});

  Future<void> dispose();
}
