import 'package:flutter/widgets.dart';
import 'package:tehillah/widgets/app_chip.dart';

/// A small fact shown as a chip (wind, kicks per side, something earned).
final class IntroFact {
  const IntroFact({required this.label, required this.icon, this.tone = ChipTone.neutral});

  final String label;
  final IconData icon;
  final ChipTone tone;
}

/// A verse for a screen, already in the app language.
final class IntroVerse {
  const IntroVerse({
    required this.text,
    required this.reference,
    required this.language,
    this.translationLabel,
    this.onReadChapter,
    this.onShare,
  });

  final String text;
  final String reference;
  final String language;
  final String? translationLabel;
  final VoidCallback? onReadChapter;
  final VoidCallback? onShare;
}
