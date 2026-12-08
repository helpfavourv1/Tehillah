/// Spoken commentary: a line read aloud in the phone's own voice.
abstract interface class CommentaryPort {
  /// Reads [text] in [languageTag] (for example `es-ES`), cutting off whatever
  /// is still being said. Says nothing when commentary is off or the phone has
  /// no voice for that language; it never says a line in the wrong language.
  Future<void> speak(String text, {required String languageTag});

  /// Stops speaking at once.
  Future<void> stop();

  void setEnabled({required bool enabled});

  Future<void> dispose();
}
