import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:tehillah/app/router.dart';
import 'package:tehillah/core/models/verse.dart';
import 'package:tehillah/l10n/labels.dart';
import 'package:tehillah/providers/app_scope.dart';
import 'package:tehillah/providers/feedback_provider.dart';
import 'package:tehillah/screens/stage_intro_screen.dart';

/// A bundled verse as the screens show it, with "Read the chapter" opening the
/// reader at that verse and "Share" handing the text to the system share sheet.
IntroVerse verseIntro(BuildContext context, AppServices s, Labels labels, Verse verse) {
  final String reference = labels.verseReference(verse.ref);
  return IntroVerse(
    text: verse.text,
    reference: reference,
    language: verse.language,
    onReadChapter: () => unawaited(
      Navigator.of(context).pushNamed(AppRoutes.reader, arguments: verse.ref),
    ),
    onShare: () => unawaited(shareVerseText(s, labels, '${verse.text}\n— $reference')),
  );
}

/// Shares [text] and tells the player if the share sheet failed.
Future<void> shareVerseText(AppServices s, Labels labels, String text) async {
  final bool ok = await s.share.shareText(text);
  if (!ok) {
    s.feedback.show(labels.l.feedbackShareFailed, tone: FeedbackTone.failure);
  }
}
