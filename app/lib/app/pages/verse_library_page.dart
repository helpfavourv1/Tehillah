import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:tehillah/app/labels_of.dart';
import 'package:tehillah/app/router.dart';
import 'package:tehillah/app/verse_intro.dart';
import 'package:tehillah/core/models/curated_verse.dart';
import 'package:tehillah/core/models/verse.dart';
import 'package:tehillah/core/models/verse_ref.dart';
import 'package:tehillah/l10n/labels.dart';
import 'package:tehillah/providers/app_scope.dart';
import 'package:tehillah/screens/verse_library_screen.dart';
import 'package:tehillah/widgets/ad_slot.dart';

/// Every bundled verse, filterable by the moment it suits.
class VerseLibraryPage extends StatefulWidget {
  const VerseLibraryPage({super.key});

  @override
  State<VerseLibraryPage> createState() => _VerseLibraryPageState();
}

class _VerseLibraryPageState extends State<VerseLibraryPage> {
  String? _filter;

  VerseMoment? _moment() {
    for (final VerseMoment m in VerseMoment.values) {
      if (m.name == _filter) {
        return m;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final AppServices s = AppScope.of(context);
    return ListenableBuilder(
      listenable: s.verses,
      builder: (BuildContext context, Widget? child) {
        final Labels labels = labelsOf(context);
        final List<Verse> verses = s.verses.library(moment: _moment());
        return VerseLibraryScreen(
          labels: labels.verseLibrary(),
          filters: <LibraryFilter>[
            LibraryFilter(id: null, label: labels.l.vlibAll),
            for (final VerseMoment m in VerseMoment.values)
              LibraryFilter(id: m.name, label: labels.momentName(m)),
          ],
          selectedFilter: _filter,
          verses: <LibraryVerse>[
            for (final Verse v in verses)
              LibraryVerse(
                id: v.ref.toString(),
                text: v.text,
                reference: labels.verseReference(v.ref),
                language: v.language,
              ),
          ],
          onFilter: (String? id) => setState(() => _filter = id),
          onReadChapter: (LibraryVerse v) => unawaited(
            Navigator.of(context).pushNamed(AppRoutes.reader, arguments: VerseRef.parse(v.id)),
          ),
          onShare: (LibraryVerse v) =>
              unawaited(shareVerseText(s, labels, '${v.text}\n— ${v.reference}')),
          onBack: () => Navigator.of(context).pop(),
          bottom: AdSlot(
            state: s.ads,
            onMetrics: (int widthDp, bool keyboardOpen) {
              s.ads.requestBanner(widthDp);
              s.ads.setKeyboardOpen(keyboardOpen);
            },
            bannerBuilder: s.bannerBuilder,
          ),
        );
      },
    );
  }
}
