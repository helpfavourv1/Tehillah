import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:tehillah/app/labels_of.dart';
import 'package:tehillah/core/models/bookmark.dart';
import 'package:tehillah/core/models/verse_ref.dart';
import 'package:tehillah/l10n/labels.dart';
import 'package:tehillah/providers/app_scope.dart';
import 'package:tehillah/providers/bookmark_provider.dart';
import 'package:tehillah/providers/reader_provider.dart';
import 'package:tehillah/screens/bookmarks_screen.dart';
import 'package:tehillah/screens/reader_screen.dart';
import 'package:tehillah/widgets/ad_slot.dart';

typedef _Key = ({VerseRef ref, String language});

/// Saved verses: every bookmark, then verses that are only highlighted.
class BookmarksPage extends StatefulWidget {
  const BookmarksPage({super.key});

  @override
  State<BookmarksPage> createState() => _BookmarksPageState();
}

class _BookmarksPageState extends State<BookmarksPage> {
  Map<String, String> _texts = const <String, String>{};
  AppServices? _services;
  int _generation = 0;

  List<_Key> _keys(MarksState m) {
    final List<_Key> keys = <_Key>[
      for (final Bookmark b in m.bookmarks) (ref: b.ref, language: b.language),
    ];
    for (final Highlight h in m.highlights) {
      final _Key key = (ref: h.ref, language: h.language);
      if (!keys.contains(key)) {
        keys.add(key);
      }
    }
    return keys;
  }

  Future<void> _load() async {
    final AppServices s = _services!;
    final int generation = ++_generation;
    final Map<String, String> texts = await s.reader.textsFor(_keys(s.bookmarks.value));
    if (mounted && generation == _generation) {
      setState(() => _texts = texts);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_services == null) {
      final AppServices s = AppScope.of(context);
      _services = s;
      s.bookmarks.addListener(_onMarks);
      unawaited(_load());
    }
  }

  void _onMarks() => unawaited(_load());

  @override
  void dispose() {
    _services?.bookmarks.removeListener(_onMarks);
    super.dispose();
  }

  String _id(_Key k) => '${k.language}|${k.ref}';

  Future<void> _open(AppServices s, _Key key) async {
    final NavigatorState nav = Navigator.of(context);
    if (s.locale.value.readerLanguage != key.language) {
      s.locale.setReaderLanguage(key.language);
    }
    final Completer<void> settled = Completer<void>();
    void check() {
      final ReaderState r = s.reader.value;
      if (r.language == key.language && r.status != ReaderStatus.loading && r.status != ReaderStatus.idle) {
        if (!settled.isCompleted) {
          settled.complete();
        }
      }
    }

    s.reader.addListener(check);
    check();
    await settled.future.timeout(const Duration(seconds: 5), onTimeout: () {});
    s.reader.removeListener(check);
    if (s.reader.value.ready) {
      s.reader.openRef(key.ref);
    }
    nav.pop();
  }

  @override
  Widget build(BuildContext context) {
    final AppServices s = AppScope.of(context);
    return ListenableBuilder(
      listenable: s.bookmarks,
      builder: (BuildContext context, Widget? child) {
        final Labels labels = labelsOf(context);
        final MarksState m = s.bookmarks.value;
        final List<_Key> keys = _keys(m);
        return BookmarksScreen(
          labels: labels.bookmarks(),
          items: <SavedVerse>[
            for (final _Key k in keys)
              if (_texts[_id(k)] case final String text)
                SavedVerse(
                  id: _id(k),
                  reference: labels.verseReference(k.ref),
                  text: text,
                  language: k.language,
                  bookmarked: m.isBookmarked(k.ref, k.language),
                  highlight: switch (m.highlightOf(k.ref, k.language)) {
                    final HighlightColor c => MarkTone.values.byName(c.name),
                    null => null,
                  },
                ),
          ],
          onOpen: (SavedVerse item) {
            final String id = item.id;
            for (final _Key k in keys) {
              if (_id(k) == id) {
                unawaited(_open(s, k));
                return;
              }
            }
          },
          onRemove: (SavedVerse item) {
            final String id = item.id;
            for (final _Key k in keys) {
              if (_id(k) != id) {
                continue;
              }
              if (m.isBookmarked(k.ref, k.language)) {
                s.bookmarks.toggleBookmark(k.ref, k.language);
              } else {
                s.bookmarks.setHighlight(k.ref, k.language, null);
              }
              return;
            }
          },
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
