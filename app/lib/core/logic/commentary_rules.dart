/// The moments of a kick that the commentator speaks about.
enum CommentaryMoment { kickoff, goal, saved, post, wide }

/// The lines for each moment, already in the language in force. Every moment
/// has at least one line.
final class CommentaryLines {
  CommentaryLines(Map<CommentaryMoment, List<String>> byMoment)
      : byMoment = <CommentaryMoment, List<String>>{
          for (final CommentaryMoment m in CommentaryMoment.values)
            m: List<String>.unmodifiable(byMoment[m] ?? const <String>[]),
        } {
    for (final CommentaryMoment m in CommentaryMoment.values) {
      if (this.byMoment[m]!.isEmpty) {
        throw ArgumentError('No commentary lines for ${m.name}');
      }
    }
  }

  final Map<CommentaryMoment, List<String>> byMoment;
}

/// Chooses which line to speak, so the same moment never repeats a line twice
/// running and two matches do not start on the same line. Pure and
/// deterministic for a given seed.
final class CommentaryScript {
  CommentaryScript({this.seed = 0});

  /// Offsets the first line of each moment (the match seed).
  final int seed;

  final Map<CommentaryMoment, int> _used = <CommentaryMoment, int>{};

  /// The next line for [moment].
  String next(CommentaryLines lines, CommentaryMoment moment) {
    final List<String> options = lines.byMoment[moment]!;
    final int used = _used[moment] ?? 0;
    _used[moment] = used + 1;
    return options[(seed.abs() + moment.index + used) % options.length];
  }
}

/// Which voice to ask the phone for.
abstract final class CommentaryVoice {
  static const Map<String, String> _tags = <String, String>{
    'en': 'en-US',
    'es': 'es-ES',
    'fr': 'fr-FR',
    'de': 'de-DE',
    'pt': 'pt-BR',
    'ar': 'ar',
    'hi': 'hi-IN',
    'ja': 'ja-JP',
    'ko': 'ko-KR',
    'zh': 'zh-CN',
    'he': 'he-IL',
  };

  /// The speech tag for an app language code (`es`, `pt`, `zh`), or null for a
  /// language the app has no commentary in.
  static String? tagFor(String languageCode) => _tags[languageCode];
}
