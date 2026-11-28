import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:tehillah/app/labels_of.dart';
import 'package:tehillah/app/router.dart';
import 'package:tehillah/app/sheets/download_sheet.dart';
import 'package:tehillah/core/models/bible_book.dart';
import 'package:tehillah/core/models/bookmark.dart';
import 'package:tehillah/core/models/language_codes.dart';
import 'package:tehillah/core/models/language_names.dart';
import 'package:tehillah/core/models/settings_model.dart';
import 'package:tehillah/core/models/verse_ref.dart';
import 'package:tehillah/l10n/labels.dart';
import 'package:tehillah/providers/app_scope.dart';
import 'package:tehillah/providers/bookmark_provider.dart';
import 'package:tehillah/providers/feedback_provider.dart';
import 'package:tehillah/providers/pack_provider.dart';
import 'package:tehillah/providers/reader_provider.dart';
import 'package:tehillah/screens/reader_language_sheet.dart';
import 'package:tehillah/screens/reader_picker_sheet.dart';
import 'package:tehillah/screens/reader_screen.dart';
import 'package:tehillah/screens/reader_settings_sheet.dart';
import 'package:tehillah/screens/reader_theme_sheet.dart';
import 'package:tehillah/screens/verse_actions_sheet.dart';
import 'package:tehillah/theme/app_theme.dart';
import 'package:tehillah/theme/tokens.dart';
import 'package:tehillah/widgets/ad_slot.dart';
import 'package:tehillah/widgets/bottom_sheet.dart';

PaletteMode _modeFor(ReaderTheme theme) => switch (theme) {
      ReaderTheme.light => PaletteMode.light,
      ReaderTheme.dark => PaletteMode.dark,
      ReaderTheme.sepia => PaletteMode.sepia,
    };

MarkTone _toneOf(HighlightColor c) => MarkTone.values.byName(c.name);

HighlightColor _colorOf(MarkTone t) => HighlightColor.values.byName(t.name);

/// The Bible reader. Opening it from a verse card passes the verse to show;
/// opening it from Settings passes nothing and resumes where the player was.
class ReaderPage extends StatefulWidget {
  const ReaderPage({this.ref, super.key});

  final VerseRef? ref;

  @override
  State<ReaderPage> createState() => _ReaderPageState();
}

class _ReaderPageState extends State<ReaderPage> {
  bool _ready = false;
  bool _prompted = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) {
      return;
    }
    _ready = true;
    final AppServices s = AppScope.of(context);
    unawaited(_open(s));
  }

  Future<void> _open(AppServices s) async {
    await s.reader.load();
    final VerseRef? ref = widget.ref;
    if (ref != null && s.reader.value.ready) {
      s.reader.openRef(ref);
    }
  }

  void _promptIfMissing(AppServices s) {
    if (_prompted || s.reader.value.status != ReaderStatus.missingPack) {
      return;
    }
    _prompted = true;
    final String language = s.reader.value.language;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        unawaited(showDownloadSheet(context, language));
      }
    });
  }

  ReaderView _view(ReaderStatus status) => switch (status) {
        ReaderStatus.idle || ReaderStatus.loading => ReaderView.loading,
        ReaderStatus.missingPack => ReaderView.missingPack,
        ReaderStatus.failed => ReaderView.failed,
        ReaderStatus.ready => ReaderView.ready,
      };

  Map<int, VerseMark> _marks(ReaderState r, MarksState m) {
    final String? book = r.book;
    if (book == null) {
      return const <int, VerseMark>{};
    }
    return <int, VerseMark>{
      for (int v = 1; v <= r.verses.length; v++)
        if (m.isBookmarked(VerseRef(book, r.chapter, v), r.language) ||
            m.highlightOf(VerseRef(book, r.chapter, v), r.language) != null)
          v: VerseMark(
            bookmarked: m.isBookmarked(VerseRef(book, r.chapter, v), r.language),
            highlight: switch (m.highlightOf(VerseRef(book, r.chapter, v), r.language)) {
              final HighlightColor c => _toneOf(c),
              null => null,
            },
          ),
    };
  }

  void _sheet(String title, WidgetBuilder builder) {
    final Labels labels = labelsOf(context);
    unawaited(showAppBottomSheet<void>(
      context: context,
      title: title,
      barrierLabel: labels.l.commonClose,
      builder: builder,
    ));
  }

  void _pickChapter(AppServices s, Labels labels) {
    final ReaderState r = s.reader.value;
    _sheet(labels.l.readerChooseChapter, (BuildContext c) => ReaderPickerSheet(
          labels: labels.readerPicker(),
          books: <PickerBook>[
            for (final BibleBook b in r.books)
              PickerBook(
                id: b.osisId,
                name: labels.bookName(b.osisId),
                chapters: b.chapters,
                isNewTestament: b.order >= 39,
              ),
          ],
          currentBook: r.book,
          currentChapter: r.chapter,
          onPick: (String book, int chapter) {
            s.reader.goTo(book, chapter);
            Navigator.of(c).pop();
          },
        ));
  }

  void _theme(AppServices s, Labels labels) {
    _sheet(labels.l.readerTheme, (BuildContext c) => ListenableBuilder(
          listenable: s.theme,
          builder: (BuildContext c, Widget? w) => ReaderThemeSheet(
            labels: labels.readerTheme(),
            current: s.theme.value.readerTheme,
            onPick: (ReaderTheme t) {
              s.theme.setReaderTheme(t);
              Navigator.of(c).pop();
            },
          ),
        ));
  }

  void _language(AppServices s, Labels labels) {
    _sheet(labels.l.readerLanguage, (BuildContext c) => ListenableBuilder(
          listenable: Listenable.merge(<Listenable>[s.packs, s.locale]),
          builder: (BuildContext c, Widget? w) => ReaderLanguageSheet(
            labels: labels.readerLanguage(),
            current: s.locale.value.readerLanguage,
            languages: <ReaderLanguage>[
              for (final String code in LanguageCodes.all)
                () {
                  final PackStatus st = s.packs.value.of(code);
                  return ReaderLanguage(
                    code: code,
                    name: LanguageNames.of(code),
                    state: switch (st.phase) {
                      PackPhase.installed => LanguagePackState.installed,
                      PackPhase.downloading => LanguagePackState.downloading,
                      PackPhase.failed || PackPhase.blocked => LanguagePackState.failed,
                      PackPhase.notInstalled => LanguagePackState.notInstalled,
                    },
                    progress: st.progress,
                    detail: st.error == null ? null : labels.packError(st.error!.code),
                  );
                }(),
            ],
            onPick: (ReaderLanguage language) {
              s.locale.setReaderLanguage(language.code);
              Navigator.of(c).pop();
            },
          ),
        ));
  }

  void _settings(AppServices s, Labels labels) {
    _sheet(labels.l.readerSettings, (BuildContext c) => ListenableBuilder(
          listenable: s.reader,
          builder: (BuildContext c, Widget? w) => ReaderSettingsSheet(
            labels: labels.readerSettings(),
            textScale: s.reader.value.textScale,
            language: s.reader.value.language,
            onTextScale: s.reader.setTextScale,
            onOpenBookmarks: () {
              Navigator.of(c).pop();
              unawaited(Navigator.of(context).pushNamed(AppRoutes.bookmarks));
            },
          ),
        ));
  }

  void _verse(AppServices s, Labels labels, int verse) {
    final ReaderState r = s.reader.value;
    final String? book = r.book;
    if (book == null || verse < 1 || verse > r.verses.length) {
      return;
    }
    final VerseRef ref = VerseRef(book, r.chapter, verse);
    final String language = r.language;
    final String text = r.verses[verse - 1];
    _sheet(labels.verseReference(ref), (BuildContext c) => VerseActionsSheet(
          labels: labels.verseActions(),
          bookmarked: s.bookmarks.value.isBookmarked(ref, language),
          highlight: switch (s.bookmarks.value.highlightOf(ref, language)) {
            final HighlightColor h => _toneOf(h),
            null => null,
          },
          onToggleBookmark: () {
            final bool on = s.bookmarks.toggleBookmark(ref, language);
            Navigator.of(c).pop();
            s.feedback.show(on ? labels.l.feedbackBookmarkAdded : labels.l.feedbackBookmarkRemoved);
          },
          onHighlight: (MarkTone? tone) {
            s.bookmarks.setHighlight(ref, language, tone == null ? null : _colorOf(tone));
            Navigator.of(c).pop();
          },
          onShare: () {
            Navigator.of(c).pop();
            unawaited(_share(s, labels, '$text\n— ${labels.verseReference(ref)}'));
          },
        ));
  }

  Future<void> _share(AppServices s, Labels labels, String text) async {
    final bool ok = await s.share.shareText(text);
    if (!ok) {
      s.feedback.show(labels.l.feedbackShareFailed, tone: FeedbackTone.failure);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppServices s = AppScope.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[s.reader, s.bookmarks, s.theme, s.locale]),
      builder: (BuildContext context, Widget? child) {
        final Labels labels = labelsOf(context);
        final ReaderState r = s.reader.value;
        _promptIfMissing(s);
        final String title = r.book == null
            ? labels.l.readerTitle
            : '${labels.bookName(r.book!)} ${labels.fmt.integer(r.chapter)}';
        final Widget screen = ReaderScreen(
          labels: labels.reader(),
          view: _view(r.status),
          title: title,
          language: r.language,
          verses: r.verses,
          textScale: r.textScale,
          marks: _marks(r, s.bookmarks.value),
          focusVerse: r.focusVerse,
          hasPrevious: r.hasPrevious,
          hasNext: r.hasNext,
          onPrevious: r.hasPrevious ? s.reader.previous : null,
          onNext: r.hasNext ? s.reader.next : null,
          onBack: () => Navigator.of(context).pop(),
          onPickChapter: () => _pickChapter(s, labels),
          onSearch: () => unawaited(Navigator.of(context).pushNamed(AppRoutes.readerSearch)),
          onTheme: () => _theme(s, labels),
          onLanguage: () => _language(s, labels),
          onSettings: () => _settings(s, labels),
          onVerseTap: (int v) => _verse(s, labels, v),
          onDownload: () => unawaited(showDownloadSheet(context, r.language)),
          onRetry: () => unawaited(s.reader.load()),
          bottom: AdSlot(
            state: s.ads,
            onMetrics: (int widthDp, bool keyboardOpen) {
              s.ads.requestBanner(widthDp);
              s.ads.setKeyboardOpen(keyboardOpen);
            },
            bannerBuilder: s.bannerBuilder,
          ),
        );
        return AppTheme(
          data: AppThemeData.forMode(
            _modeFor(s.theme.value.readerTheme),
            locale: Localizations.localeOf(context),
          ),
          child: screen,
        );
      },
    );
  }
}
